package putaran

import (
	"chain"
	"chain/banker"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
)

// NOTE on test style: testing.SetRealm must be called directly in the
// test function body — it overrides the realm of the frame that calls
// it, so wrapping it in a helper would override the helper's frame
// instead and the crossing calls below would not see a user caller.

func resetState() {
	circles = nil
	nextID = 1
}

func sendUgnot(amt int64) {
	testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: amt}})
}

func TestCreateAndJoin(cur realm, t *testing.T) {
	defer resetState()

	alice := testutils.TestAddress("alice")
	bob := testutils.TestAddress("bob")
	carol := testutils.TestAddress("carol")
	dave := testutils.TestAddress("dave")

	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginCaller(alice)
	id := CreateCircle(cross(cur), "Keluarga Besar", 100, 3)
	uassert.Equal(t, uint64(1), id)

	c := findCircle(id)
	uassert.Equal(t, statusOpen, c.Status)
	uassert.Equal(t, 1, len(c.Members))
	uassert.Equal(t, alice, c.Creator)

	testing.SetRealm(testing.NewUserRealm(bob))
	testing.SetOriginCaller(bob)
	JoinCircle(cross(cur), id)
	uassert.Equal(t, statusOpen, c.Status)
	uassert.Equal(t, 2, len(c.Members))

	// Joining twice is rejected.
	uassert.AbortsWithMessage(t, cur, "already a member", func() { JoinCircle(cross(cur), id) })

	// The last seat activates the circle and starts round 1.
	testing.SetRealm(testing.NewUserRealm(carol))
	testing.SetOriginCaller(carol)
	JoinCircle(cross(cur), id)
	uassert.Equal(t, statusActive, c.Status)
	uassert.Equal(t, 1, c.Round)

	// A full circle no longer accepts joins.
	testing.SetRealm(testing.NewUserRealm(dave))
	testing.SetOriginCaller(dave)
	uassert.AbortsWithMessage(t, cur, "circle is not open", func() { JoinCircle(cross(cur), id) })
}

func TestCreateValidation(cur realm, t *testing.T) {
	defer resetState()

	alice := testutils.TestAddress("alice")
	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginCaller(alice)

	uassert.AbortsWithMessage(t, cur, "circle name must not be empty", func() {
		CreateCircle(cross(cur), "   ", 100, 3)
	})
	uassert.AbortsWithMessage(t, cur, "contribution must be positive", func() {
		CreateCircle(cross(cur), "Tabungan", 0, 3)
	})
	uassert.AbortsWithMessage(t, cur, "max members out of range", func() {
		CreateCircle(cross(cur), "Tabungan", 100, 2)
	})
	uassert.AbortsWithMessage(t, cur, "max members out of range", func() {
		CreateCircle(cross(cur), "Tabungan", 100, 13)
	})
	uassert.Equal(t, 0, CircleCount())
}

func TestFullRotation(cur realm, t *testing.T) {
	defer resetState()

	alice := testutils.TestAddress("alice")
	bob := testutils.TestAddress("bob")
	carol := testutils.TestAddress("carol")
	dave := testutils.TestAddress("dave")

	// Fund the realm account so pots can be paid out; each Contribute call
	// below pairs IssueCoins (coins landing) with SetOriginSend (the send
	// envelope the realm verifies).
	pkgAddr := chain.PackageAddress("gno.land/r/g1aqhhynum35ng7uusx6sermp7ajug2jh5tx8j3c/putaran")
	testing.IssueCoins(pkgAddr, chain.Coins{{Denom: "ugnot", Amount: 1000000}})

	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginCaller(alice)
	id := CreateCircle(cross(cur), "Arisan RT", 100, 3)
	testing.SetRealm(testing.NewUserRealm(bob))
	testing.SetOriginCaller(bob)
	JoinCircle(cross(cur), id)
	testing.SetRealm(testing.NewUserRealm(carol))
	testing.SetOriginCaller(carol)
	JoinCircle(cross(cur), id)

	c := findCircle(id)
	uassert.Equal(t, statusActive, c.Status)

	// contribute sends the exact contribution as the currently-set user.
	// The caller must SetRealm in this test body first (see note above).
	contribute := func() {
		sendUgnot(100)
		Contribute(cross(cur), id)
	}

	// Wrong amount is rejected before any state changes.
	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginCaller(alice)
	sendUgnot(50)
	uassert.AbortsWithMessage(t, cur, "must send exactly the contribution amount", func() {
		Contribute(cross(cur), id)
	})
	uassert.Equal(t, 0, len(c.Contributed))

	// Non-members cannot contribute.
	testing.SetRealm(testing.NewUserRealm(dave))
	testing.SetOriginCaller(dave)
	sendUgnot(100)
	uassert.AbortsWithMessage(t, cur, "not a member", func() { Contribute(cross(cur), id) })

	b := banker.NewReadonlyBanker()
	aliceBefore := b.GetCoin(alice, denom)

	// Round 1: pot of 300 goes to the first member (alice).
	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginCaller(alice)
	contribute()
	testing.SetRealm(testing.NewUserRealm(bob))
	testing.SetOriginCaller(bob)
	contribute()

	// Contributing twice in one round is rejected.
	sendUgnot(100)
	uassert.AbortsWithMessage(t, cur, "already contributed this round", func() {
		Contribute(cross(cur), id)
	})

	testing.SetRealm(testing.NewUserRealm(carol))
	testing.SetOriginCaller(carol)
	contribute()
	uassert.Equal(t, 2, c.Round)
	uassert.Equal(t, 1, len(c.Payouts))
	uassert.Equal(t, alice, c.Payouts[0].Recipient)
	uassert.Equal(t, int64(300), c.Payouts[0].Amount)
	uassert.Equal(t, aliceBefore+300, b.GetCoin(alice, denom))
	uassert.Equal(t, 0, len(c.Contributed))

	// Round 2: pot goes to bob.
	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginCaller(alice)
	contribute()
	testing.SetRealm(testing.NewUserRealm(bob))
	testing.SetOriginCaller(bob)
	contribute()
	testing.SetRealm(testing.NewUserRealm(carol))
	testing.SetOriginCaller(carol)
	contribute()
	uassert.Equal(t, 3, c.Round)
	uassert.Equal(t, bob, c.Payouts[1].Recipient)

	// Round 3: pot goes to carol, then the circle is completed.
	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginCaller(alice)
	contribute()
	testing.SetRealm(testing.NewUserRealm(bob))
	testing.SetOriginCaller(bob)
	contribute()
	testing.SetRealm(testing.NewUserRealm(carol))
	testing.SetOriginCaller(carol)
	contribute()
	uassert.Equal(t, statusCompleted, c.Status)
	uassert.Equal(t, 3, len(c.Payouts))
	uassert.Equal(t, carol, c.Payouts[2].Recipient)

	// A completed circle accepts no further contributions.
	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginCaller(alice)
	sendUgnot(100)
	uassert.AbortsWithMessage(t, cur, "circle is not active", func() { Contribute(cross(cur), id) })
}

func TestRenderSmoke(cur realm, t *testing.T) {
	defer resetState()

	alice := testutils.TestAddress("alice")
	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginCaller(alice)
	CreateCircle(cross(cur), "Arisan RT", 100, 3)

	list := Render("")
	uassert.True(t, list != "", "circle list render must not be empty")
	detail := Render("1")
	uassert.True(t, detail != "", "circle detail render must not be empty")
	uassert.Equal(t, "circle not found", Render("99"))
	uassert.Equal(t, "invalid circle id", Render("abc"))
}
