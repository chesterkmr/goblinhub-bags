# GoblinHub Bags

A WoW Forever addon that shows the vendor price of everything in your bags, by type and by quality, and puts a small sign on each item.

- Open your bags, and a row above them adds up the vendor price of everything inside.
- Point at a sign in that row, such as the sword or the green ring. Your weapons or your green items light up in the bags, and the row shows what they're worth.
- The sign on an item shows its type, and a check marks quest items that a finished quest has left in your bags.
- If you have the addon TradeSkillMaster, you also see what your items are worth at the auction house.

Everything but the auction prices works without any other addon. GoblinHub Bags is still in development, and its own texts are in English, whatever language your game is in. If you want to see your gold or XP per hour too, there's [GoblinHub Gold](https://github.com/chesterkmr/goblinhub-gold) and [GoblinHub XP](https://github.com/chesterkmr/goblinhub-xp).

[Install](#install) · [Commands](#commands) · [Report a problem](#report-a-problem)

## The price row

The row opens with your bags. Its signs with a picture are item types and the colored rings are item quality, so a green sword counts for two of them. At first you see 12 of the 19 signs. You can add the others, such as leftover quest items, keys and BoE gear, in the [options](#options).

- The price counts all the bags you carry, but not the bank and the keyring. Only items in an open bag can light up.
- The vendor prices come from the game, which may list one for an item that no vendor buys, so try selling a single piece before you buy more to resell.
- Items without a vendor price light up too. They just don't add to the price.
- The row covers what's above your bags, such as a part of the quest list. The coin at the top of your backpack closes it until you open your bags again. If you only want the row when you click the coin, untick "Open with the bags" in the options.
- While a bag is open, you can't move the row. If there's no room above the bags, it gets smaller or moves beside them.
- If another addon replaces the game's bags, type `/goblinbags` to open the row, and drag it where you want it. You get the prices, but nothing lights up, and your items have no signs.

## Signs on your items

The sign is in the upper right corner of the item, in a ring with the color of its quality. Point at "Item signs" in the [options](#options) for a list of all signs, or untick it to turn them off. Items in the bank have none.

Weapons and armor also show "BoE" if they bind when you equip them, and a small lock once they're soulbound.

A check means that the item seems to be left over from a quest you've finished. Point at it, and the tooltip tells you why. Not every leftover gets one. Some items never do, for example because several quests use them, and what's left from quests you handed in before you installed GoblinHub Bags usually has none.

**A check doesn't mean that you can throw the item away.** A quest in your log or a later one may still need it, and GoblinHub Bags can't always tell. If you sell or delete such an item by mistake, it can be gone for good. The addon never sells, deletes or moves anything itself.

If you use Simple Item Level, the sign can cover its number. You can move the number to another corner in that addon.

## Auction prices

If you have TradeSkillMaster and its desktop app, the row shows a second price called "Auction" below "Vendor". It's the market value of your items on your realm, or the average of your region if your realm has none.

- It's what sellers ask, which for some items is far more than buyers pay, and the auction house cut isn't taken off.
- "Auction" leaves out soulbound items, gray items and items without an auction price, so it can be lower than "Vendor".
- New prices count after you log in or type `/reload`.
- To hide the second price, untick "Auction prices" on the page Price Row in the options. If the box is gray, the note beside it says why.

Auction prices: Pricing data from TradeSkillMaster (https://tradeskillmaster.com). GoblinHub Bags is neither from TradeSkillMaster nor endorsed by it.

## Options

There are two pages in the game's options, under AddOns. `/goblinbags options` opens the first one, and the gear at the right end of the row opens the second.

- GoblinHub Bags: the text size, the signs on your items, how items light up, and Reset Position for a row you've moved.
- Price Row: the size of the row, its signs, the auction prices, and whether it opens with your bags.

GoblinHub Bags is also in the game's addon list at the minimap. Click it to show or hide the row, or right-click it for the options.

## Install

1. Open the [Releases page](https://github.com/chesterkmr/goblinhub-bags/releases). Under Assets of the newest version, download the zip whose name starts with `GoblinHubBags`, not "Source code".
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns`, so that `AddOns/GoblinHubBags/GoblinHubBags.toc` exists.
3. Start the game. If it's already running, restart it.

To update, replace the old `GoblinHubBags` folder with the new one and restart the game. Your settings are kept.

If the game lists GoblinHub Bags as out of date, tick "Load out of date AddOns" in the AddOns list.

## Commands

| Command | What it does |
|---|---|
| `/goblinbags` | Shows or hides the price row, also while your bags are closed |
| `/goblinbags options` | Opens the options |

## Report a problem

Open an issue on the [Issues page](https://github.com/chesterkmr/goblinhub-bags/issues). Say which version of GoblinHub Bags you have, which language your game is in and what you did, and add a screenshot or the text of the Lua error.

If it's about an item, name it and add a screenshot of its tooltip. If the item has a check although a quest still needs it, name the quest too. If the row is in the wrong place, say which other addons change your bags.

## Development

There's no build step. `sh tools/check.sh` runs all checks and needs `luacheck` and `luajit`. On Windows, run it in Git Bash.

## License

MIT, see [LICENSE](LICENSE), except for the item numbers in `GuardList.lua`.

Those numbers are data from [Efficient Games](https://efficient.games), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). They come from [this dataset](https://github.com/JIVESCORP/eg-link-output-wowf) and were changed: reduced to items that several quests name or that start a daily or weekly quest, and five numbers were added by hand.
