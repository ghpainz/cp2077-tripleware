module TripleWare

func TW_IDName(id: TweakDBID) -> String = TDBID.ToStringDEBUG(id)

// Bir eşya kaydının Blackwall ile ilgili olabilecek alanlarını CET loguna yazar (teşhis için).
public func TW_DumpRecord(id: TweakDBID) {
    let name = TW_IDName(id);
    if !IsDefined(TweakDBInterface.GetItemRecord(id)) {
        FTLog(s"[TripleWare-Dump] \(name) BULUNAMADI");
        return;
    }

    let fkFields = [
        "slotPartList", "slotPartListPreset", "OnAttach", "OnEquip", "OnLooted",
        "objectActions", "abilities", "statModifiers", "statModifierGroups",
        "attachmentSlots", "connections", "equipPrereqs", "gameplayRestrictions"
    ];
    for field in fkFields {
        let values = TweakDBInterface.GetForeignKeyArray(id + TDBID.Create("." + field));
        if ArraySize(values) > 0 {
            let line = "";
            for value in values {
                line += TW_IDName(value) + " ";
            }
            FTLog(s"[TripleWare-Dump] \(name).\(field) = [\(line)]");

            // Bir seviye aşağısı: parça yuvası / önceden takılı parça kayıtları
            for value in values {
                let subFields = ["slot", "itemPartPreset", "itemPartList", "item", "effectors", "stats"];
                for subField in subFields {
                    let subFlat = TweakDBInterface.GetFlat(value + TDBID.Create("." + subField));
                    if IsDefined(subFlat) {
                        let subValues = TweakDBInterface.GetForeignKeyArray(value + TDBID.Create("." + subField));
                        let subLine = "";
                        for subValue in subValues {
                            subLine += TW_IDName(subValue) + " ";
                        }
                        if ArraySize(subValues) == 0 {
                            subLine = TW_IDName(FromVariant<TweakDBID>(subFlat));
                        }
                        FTLog(s"[TripleWare-Dump]   \(TW_IDName(value)).\(subField) = \(subLine)");
                    }
                }
            }
        }
    }

    let tags = FromVariant<array<CName>>(TweakDBInterface.GetFlat(id + t".tags"));
    let tagLine = "";
    for tag in tags {
        tagLine += NameToString(tag) + " ";
    }
    FTLog(s"[TripleWare-Dump] \(name).tags = [\(tagLine)]");
}

// Sandevistan / Berserk / Capacity Booster normalde cyberdeck ile aynı fiziksel
// ek-yuvaya (AttachmentSlots.SystemReplacementCW) takılır; ikisi aynı anda takılınca
// biri diğerini söker. Her türe kendi ek-yuvasını vererek çakışmayı kaldırıyoruz.
// Militech Canto Mk.6 da ayrı ek-yuvaya alınır, böylece başka bir cyberdeck ile birlikte takılabilir.
class TripleWareTweaks extends ScriptableTweak {
    protected func OnApply() {
        let slotIDs = [
            t"DoubleWareSlots.Berserk",
            t"DoubleWareSlots.Sandevistan",
            t"DoubleWareSlots.CapacityBooster",
            t"TripleWareSlots.Canto"
        ];
        let slotNames = [
            n"DoubleWareSlots.Berserk",
            n"DoubleWareSlots.Sandevistan",
            n"DoubleWareSlots.CapacityBooster",
            n"TripleWareSlots.Canto"
        ];
        let cyberwareTypes = [n"Berserk", n"Sandevistan", n"CapacityBooster"];

        let i = 0;
        while i < ArraySize(slotIDs) {
            TweakDBManager.CreateRecord(slotIDs[i], n"AttachmentSlot_Record");
            TweakDBManager.RegisterName(slotNames[i]);
            i += 1;
        }

        // Yeni ek-yuvaları oyuncu karakter kayıtlarına ekle
        let playerEntityTemplates = [
            r"base\\characters\\entities\\player\\player_wa_fpp.ent",
            r"base\\characters\\entities\\player\\player_wa_tpp.ent",
            r"base\\characters\\entities\\player\\player_wa_tpp_cutscene.ent",
            r"base\\characters\\entities\\player\\player_wa_tpp_cutscene_no_impostor.ent",
            r"base\\characters\\entities\\player\\player_wa_tpp_reflexion.ent",
            r"base\\characters\\entities\\player\\player_ma_fpp.ent",
            r"base\\characters\\entities\\player\\player_ma_tpp.ent",
            r"base\\characters\\entities\\player\\player_ma_tpp_cutscene.ent",
            r"base\\characters\\entities\\player\\player_ma_tpp_cutscene_no_impostor.ent",
            r"base\\characters\\entities\\player\\player_ma_tpp_reflexion.ent"
        ];
        let playerDisplayName = GetLocalizedTextByKey(TweakDBInterface.GetLocKeyDefault(t"Character.Player_Puppet_Base.displayName"));
        for record in TweakDBInterface.GetRecords(n"Character_Record") {
            let character = record as Character_Record;
            let isPlayer = ArrayContains(playerEntityTemplates, character.EntityTemplatePath())
                || Equals(GetLocalizedTextByKey(character.DisplayName()), playerDisplayName);
            if isPlayer {
                let characterSlots = TweakDBInterface.GetForeignKeyArray(character.GetID() + t".attachmentSlots");
                if ArrayContains(characterSlots, t"AttachmentSlots.SystemReplacementCW") {
                    for slotID in slotIDs {
                        if !ArrayContains(characterSlots, slotID) {
                            ArrayPush(characterSlots, slotID);
                        }
                    }
                    TweakDBManager.SetFlat(character.GetID() + t".attachmentSlots", characterSlots);
                    TweakDBManager.UpdateRecord(character.GetID());
                }
            }
        }

        // OS eşyalarını kendi ek-yuvalarına yönlendir
        for record in TweakDBInterface.GetRecords(n"Item_Record") {
            let placementSlots = TweakDBInterface.GetForeignKeyArray(record.GetID() + t".placementSlots");
            if ArraySize(placementSlots) > 0 {
                let cyberwareTypeFlat = TweakDBInterface.GetFlat(record.GetID() + t".cyberwareType");
                if IsDefined(cyberwareTypeFlat) {
                    let cyberwareType = FromVariant<CName>(cyberwareTypeFlat);
                    let j = 0;
                    while j < ArraySize(cyberwareTypes) {
                        if Equals(cyberwareType, cyberwareTypes[j]) {
                            TweakDBManager.SetFlat(record.GetID() + t".placementSlots", [slotIDs[j]]);
                            TweakDBManager.UpdateRecord(record.GetID());
                            break;
                        }
                        j += 1;
                    }
                }
            }
        }

        // Canto'ya eklenen Arasaka yeteneklerini doğrulamak için CET loguna yaz
        TW_DumpRecord(t"Items.HauntedCyberdeck_LegendaryPlusPlus");

        // Sandevistan + Berserk zaman yavaşlatma çakışmasını düzelt
        TweakDBManager.SetFlat(t"BaseStatusEffect.BerserkTimeDilationEffector.effectorClassName", n"");
        TweakDBManager.UpdateRecord(t"BaseStatusEffect.BerserkTimeDilationEffector");
    }
}
