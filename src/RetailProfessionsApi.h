#ifndef MOD_RETAIL_PROFESSIONS_API_H
#define MOD_RETAIL_PROFESSIONS_API_H

#include "Define.h"

class Item;
class Player;

// For other modules (mod-guild-garden). Include it with __has_include("RetailProfessionsApi.h")
// so they still build without Retail Professions.
namespace RetailProfessionsApi
{
    // A tool in the player's Gardening card (profession equipment), when they may use it;
    // nullptr otherwise. It isn't in the bags: change it, then SaveGardeningTool.
    Item* GardeningTool(Player* player, uint32 entry);

    // Saves a Gardening card tool after changing it (a Watering Can's charges).
    void SaveGardeningTool(Player* player, Item* item);

    // Reports reagents a craft gave back, as a Resourcefulness proc: the window says so and the
    // proc log counts it.
    void ReportRefund(Player* player, uint32 spell, uint32 item, uint32 count);
}

#endif // MOD_RETAIL_PROFESSIONS_API_H
