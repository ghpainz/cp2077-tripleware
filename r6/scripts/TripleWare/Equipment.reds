// Aynı anda takılamayacak eşyaları gruplar: iki Sandevistan ya da iki cyberdeck olmaz
// (oyun tek cyberdeck'e göre yapılmış; Blackwall bunun yerine deck'e ekleniyor).
public func TW_ConflictKey(recordID: TweakDBID) -> CName {
    let itemRecord = TweakDBInterface.GetItemRecord(recordID);
    if IsDefined(itemRecord) && itemRecord.TagsContains(n"Cyberdeck") {
        return n"Cyberdeck";
    }
    return TweakDBInterface.GetCName(recordID + t".cyberwareType", n"None");
}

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

// Hack menüsünü çalıştıran cyberdeck (hangi yuvada olursa olsun).
@addMethod(EquipmentSystemPlayerData)
public func TW_GetActiveCyberdeck() -> ItemID {
    return this.DW_GetTaggedItem(gamedataEquipmentArea.SystemReplacementCW, n"Cyberdeck");
}

// Oyun "aktif OS" olarak sadece 1. yuvaya bakar; aktif cyberdeck hangi yuvada olursa olsun bulunsun.
@wrapMethod(EquipmentSystemPlayerData)
public final const func GetActiveItem(equipArea: gamedataEquipmentArea, opt isLeftHandWeapon: Bool) -> ItemID {
    if Equals(equipArea, gamedataEquipmentArea.SystemReplacementCW) {
        return this.TW_GetActiveCyberdeck();
    }

    return wrappedMethod(equipArea, isLeftHandWeapon);
}

// Bir OS sökülünce oyun ortak statları (HasSandevistan, HasCyberdeck vb.) siler;
// kalan OS'lerin etkilerini yeniden uygula.
@wrapMethod(EquipmentSystemPlayerData)
private final func UnequipItem(equipAreaIndex: Int32, slotIndex: Int32, opt forceRemove: Bool) {
    let isOSArea = Equals(this.m_equipment.equipAreas[equipAreaIndex].areaType, gamedataEquipmentArea.SystemReplacementCW);
    if isOSArea {
        let removedID = this.m_equipment.equipAreas[equipAreaIndex].equipSlots[slotIndex].itemID;
        FTLog(s"[TripleWare] Sokuluyor: yuva \(slotIndex + 1) -> \(TDBID.ToStringDEBUG(ItemID.GetTDBID(removedID)))");
    }

    wrappedMethod(equipAreaIndex, slotIndex, forceRemove);

    if isOSArea {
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

// Ripperdoc'ta yeni OS takılırken: çakışan bir eşya varsa onun yerine, yoksa boş yuvaya tak.
@replaceMethod(CyberwareInventoryMiniGrid)
public final func GetSlotToEquipe(itemID: ItemID) -> Int32 {
    let conflictKey = TW_ConflictKey(ItemID.GetTDBID(itemID));
    let slotIndex = ArraySize(this.m_gridData) - 1;
    let emptyIndex = -1;
    while slotIndex >= 0 {
        if !this.m_gridData[slotIndex].IsLocked() {
            if !IsDefined(this.m_gridData[slotIndex].GetUIInventoryItem()) {
                emptyIndex = this.m_gridData[slotIndex].GetSlotIndex();
            } else {
                let equippedKey = TW_ConflictKey(this.m_gridData[slotIndex].GetUIInventoryItem().GetTweakDBID());
                if Equals(conflictKey, equippedKey) {
                    emptyIndex = this.m_gridData[slotIndex].GetSlotIndex();
                    break;
                }
            }
        }
        slotIndex -= 1;
    }
    let result = emptyIndex != -1 ? emptyIndex : (this.m_selectedSlotIndex != -1 ? this.m_selectedSlotIndex : 0);
    FTLog(s"[TripleWare] Takiliyor: \(TDBID.ToStringDEBUG(ItemID.GetTDBID(itemID))) grup=\(NameToString(conflictKey)) -> yuva \(result + 1)");
    return result;
}
