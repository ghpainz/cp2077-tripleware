// OS alanındaki tüm yuvalarda belirli etiketli (Cyberdeck/Sandevistan/Berserk) eşyayı arar.
@addMethod(EquipmentSystemPlayerData)
public func DW_GetTaggedItem(equipArea: gamedataEquipmentArea, requiredTag: CName) -> ItemID {
    let equipAreaIndex = this.GetEquipAreaIndex(equipArea);
    let numSlots = ArraySize(this.m_equipment.equipAreas[equipAreaIndex].equipSlots);
    let slotIndex = 0;

    while slotIndex < numSlots {
        let itemID = this.m_equipment.equipAreas[equipAreaIndex].equipSlots[slotIndex].itemID;
        if ItemID.IsValid(itemID) && this.CheckTagsInItem(itemID, [requiredTag]) {
            return itemID;
        }
        slotIndex += 1;
    }

    return ItemID.None();
}

@addMethod(EquipmentSystemPlayerData)
public func DW_HasTaggedItem(equipArea: gamedataEquipmentArea, requiredTag: CName) -> Bool {
    return ItemID.IsValid(this.DW_GetTaggedItem(equipArea, requiredTag));
}

// Oyun "aktif OS" olarak sadece 1. yuvaya bakar; cyberdeck hangi yuvada olursa olsun bulunsun.
@wrapMethod(EquipmentSystemPlayerData)
public final const func GetActiveItem(equipArea: gamedataEquipmentArea, opt isLeftHandWeapon: Bool) -> ItemID {
    if Equals(equipArea, gamedataEquipmentArea.SystemReplacementCW) {
        return this.DW_GetTaggedItem(equipArea, n"Cyberdeck");
    }

    return wrappedMethod(equipArea, isLeftHandWeapon);
}

// Bir OS sökülünce oyun ortak statları (HasSandevistan vb.) siler;
// kalan OS'in etkilerini yeniden uygula.
@wrapMethod(EquipmentSystemPlayerData)
private final func UnequipItem(equipAreaIndex: Int32, slotIndex: Int32, opt forceRemove: Bool) {
    wrappedMethod(equipAreaIndex, slotIndex, forceRemove);

    if Equals(this.m_equipment.equipAreas[equipAreaIndex].areaType, gamedataEquipmentArea.SystemReplacementCW) {
        let i = 0;
        let numberOfSlots = ArraySize(this.m_equipment.equipAreas[equipAreaIndex].equipSlots);
        while i < numberOfSlots {
            let itemID = this.m_equipment.equipAreas[equipAreaIndex].equipSlots[i].itemID;
            if ItemID.IsValid(itemID) {
                this.RemoveEquipGLPs(itemID);
                this.ApplyEquipGLPs(itemID);
            }
            i += 1;
        }
    }
}

// Yuva sayısını kayıt dosyasındaki değil TweakDB'deki sayıya eşitle
// (mod kaldırılınca kayıt bozulmasın diye).
@wrapMethod(EquipmentSystemPlayerData)
private final func InitializeEquipSlotsFromRecords(slotRecords: array<wref<EquipSlot_Record>>, out equipSlots: array<SEquipSlot>) {
    wrappedMethod(slotRecords, equipSlots);
    ArrayResize(equipSlots, ArraySize(slotRecords));
}

// Ripperdoc'ta yeni OS takılırken: aynı türden varsa onun yerine, yoksa boş yuvaya tak.
// Böylece iki Sandevistan aynı anda takılamaz, Cyberdeck + Sandevistan takılabilir.
@replaceMethod(CyberwareInventoryMiniGrid)
public final func GetSlotToEquipe(itemID: ItemID) -> Int32 {
    let cyberwareType = TweakDBInterface.GetCName(ItemID.GetTDBID(itemID) + t".cyberwareType", n"None");
    let slotIndex = ArraySize(this.m_gridData) - 1;
    let emptyIndex = -1;
    while slotIndex >= 0 {
        if !this.m_gridData[slotIndex].IsLocked() {
            if !IsDefined(this.m_gridData[slotIndex].GetUIInventoryItem()) {
                emptyIndex = this.m_gridData[slotIndex].GetSlotIndex();
            } else {
                let equippedType = TweakDBInterface.GetCNameDefault(this.m_gridData[slotIndex].GetUIInventoryItem().GetTweakDBID() + t".cyberwareType");
                if Equals(cyberwareType, equippedType) {
                    emptyIndex = this.m_gridData[slotIndex].GetSlotIndex();
                    break;
                }
            }
        }
        slotIndex -= 1;
    }
    return emptyIndex != -1 ? emptyIndex : (this.m_selectedSlotIndex != -1 ? this.m_selectedSlotIndex : 0);
}
