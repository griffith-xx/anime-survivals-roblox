# Gifting a game pass

## Intent

A player can buy the VIP or the Double Crest pass for a friend who is playing with them (owner, 2026-12-26).

## Design (approved by the owner)

- In the Passes window, a gift button stands beside each price, also for a player who owns the pass.
- It opens a list of the other players in the same server. One who has the pass already cannot be picked.
- Picking a player opens Roblox's purchase window. When it is paid, that player has the pass at once, and both see a short notice.
- The gift costs what the pass costs: `Gift VIP` 249 Robux, `Gift Double Crest` 599 Robux (developer products, `GiftId` in `Config.Products`).

## How

Roblox does not sell a game pass for someone else, so a gift is a developer product and the game keeps who was given what, in the DataStore of purchases (`Config.Products.StoreName`), under the receiver's key. `Passes` counts a given pass the same as one bought.

A receipt names only the buyer, so who the gift is for is written in the buyer's save before the purchase window opens. The first delivery of a receipt fixes the receiver, then writes the pass to them, then marks the receipt done; it is answered "granted" only after all three.

## Limits

- A given pass counts in this game only: Roblox does not show the receiver as owning it.
- Regional pricing is off for both gift products: with it on, a buyer in a cheaper region could buy gifts for others. A pass bought for oneself keeps regional pricing, so a gift can cost more than the pass.
- Two buyers gifting the same pass to the same player at the same moment both pay.
- Roblox asks a creator to declare that a game has gifting (Creator Dashboard).

## Approaches

| Way | Trade-off |
|---|---|
| Players in the same server (chosen) | Least code, the receiver has it at once; the friend must join first |
| Any Roblox friend, online or not | Reaches more people; needs a friend list screen, and the receiver gets it at their next join |

## Not done

Gifting the revive. A list of gifts sent or received.
