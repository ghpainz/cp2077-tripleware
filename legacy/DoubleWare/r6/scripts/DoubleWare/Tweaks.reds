module DoubleWare

// Sandevistan / Berserk / Capacity Booster normalde cyberdeck ile aynı fiziksel
// ek-yuvaya (AttachmentSlots.SystemReplacementCW) takılır; ikisi aynı anda takılınca
// biri diğerini söker. Her türe kendi ek-yuvasını vererek çakışmayı kaldırıyoruz.
class DoubleWareTweaks extends ScriptableTweak {
    protected func OnApply() {
        let slotIDs = [
            t"DoubleWareSlots.Berserk",
            t"DoubleWareSlots.Sandevistan",
            t"DoubleWareSlots.CapacityBooster"
        ];
        let slotNames = [
            n"DoubleWareSlots.Berserk",
            n"DoubleWareSlots.Sandevistan",
            n"DoubleWareSlots.CapacityBooster"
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
            let cyberwareTypeFlat = TweakDBInterface.GetFlat(record.GetID() + t".cyberwareType");
            if IsDefined(cyberwareTypeFlat) {
                let cyberwareType = FromVariant<CName>(cyberwareTypeFlat);
                let placementSlots = TweakDBInterface.GetForeignKeyArray(record.GetID() + t".placementSlots");
                if ArraySize(placementSlots) > 0 {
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

        // Sandevistan + Berserk zaman yavaşlatma çakışmasını düzelt
        TweakDBManager.SetFlat(t"BaseStatusEffect.BerserkTimeDilationEffector.effectorClassName", n"");
        TweakDBManager.UpdateRecord(t"BaseStatusEffect.BerserkTimeDilationEffector");
    }
}
