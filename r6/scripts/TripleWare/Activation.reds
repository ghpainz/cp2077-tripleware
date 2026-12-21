// OS tuşları:
//   - Normal cyberware tuşu (E / LB+RB) -> 1. OS yuvasındaki cyberware
//   - 2. yuva tuşu (varsayılan 6, Ayarlar > Kontroller'den değiştirilebilir) -> 2. OS yuvasındaki cyberware
//   - 3. yuva tuşu (varsayılan 7, Ayarlar > Kontroller'den değiştirilebilir) -> 3. OS yuvasındaki cyberware
// Yuvada Cyberdeck varsa Overclock, Sandevistan/Berserk varsa onlar çalışır.

@addMethod(EquipmentSystemPlayerData)
public func DW_GetOSItemInSlot(slotIndex: Int32) -> ItemID {
    let equipAreaIndex = this.GetEquipAreaIndex(gamedataEquipmentArea.SystemReplacementCW);
    if equipAreaIndex < 0 || slotIndex >= ArraySize(this.m_equipment.equipAreas[equipAreaIndex].equipSlots) {
        return ItemID.None();
    }
    return this.m_equipment.equipAreas[equipAreaIndex].equipSlots[slotIndex].itemID;
}

@replaceMethod(PlayerPuppet)
private final func ActivateIconicCyberware() {
    this.DW_ActivateOSSlot(0);
}

@wrapMethod(PlayerPuppet)
protected cb func OnGameAttached() -> Bool {
    wrappedMethod();

    if this.IsControlledByLocalPeer() || IsHost() {
        this.RegisterInputListener(this, n"DW_SecondOS");
        this.RegisterInputListener(this, n"TW_ThirdOS");
    }
}

@wrapMethod(PlayerPuppet)
protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
    let actionName = ListenerAction.GetName(action);
    if Equals(actionName, n"DW_SecondOS") || Equals(actionName, n"TW_ThirdOS") {
        if Equals(ListenerAction.GetType(action), gameinputActionType.BUTTON_PRESSED) {
            this.DW_ActivateOSSlot(Equals(actionName, n"DW_SecondOS") ? 1 : 2);
        }
        return false;
    }

    return wrappedMethod(action, consumer);
}

@addMethod(PlayerPuppet)
private final func DW_ActivateOSSlot(slotIndex: Int32) {
    let equipmentData = EquipmentSystem.GetData(this);
    let itemID = equipmentData.DW_GetOSItemInSlot(slotIndex);
    if !ItemID.IsValid(itemID) {
        FTLog(s"[TripleWare] Tus: yuva \(slotIndex + 1) bos");
        return;
    }

    let itemRecord = TweakDBInterface.GetItemRecord(ItemID.GetTDBID(itemID));
    let statsSystem = GameInstance.GetStatsSystem(this.GetGame());
    let playerStatsId = Cast<StatsObjectID>(this.GetEntityID());
    let psmBlackboard = this.GetPlayerStateMachineBlackboard();
    let isInVehicle = psmBlackboard.GetBool(GetAllBlackboardDefs().PlayerStateMachine.MountedToVehicle);

    let attempted = false;
    let activated = false;

    if itemRecord.TagsContains(n"Cyberdeck") {
        let characterData = PlayerDevelopmentSystem.GetData(this);
        let perkLevel = characterData.IsNewPerkBought(gamedataNewPerkType.Intelligence_Central_Milestone_3);
        // Overclock'un kendi kontrolü (perk, kısıtlamalar) TryToCycleOverclockedState içinde de yapılır
        if perkLevel > 0 {
            attempted = true;
            activated = QuickHackableHelper.TryToCycleOverclockedState(this);
        }
        FTLog(s"[TripleWare] Overclock: yuva \(slotIndex + 1), deck \(TDBID.ToStringDEBUG(ItemID.GetTDBID(itemID))), perk seviyesi \(perkLevel), acildi \(activated)");
    } else if itemRecord.TagsContains(n"Berserk") {
        if statsSystem.GetStatBoolValue(playerStatsId, gamedataStatType.HasBerserk) && !isInVehicle {
            attempted = true;
            activated = ItemActionsHelper.UseItem(this, itemID);
        }
    } else if itemRecord.TagsContains(n"Sandevistan") {
        if statsSystem.GetStatBoolValue(playerStatsId, gamedataStatType.HasSandevistan) && TimeDilationHelper.CanUseTimeDilation(this) {
            attempted = true;
            activated = ItemActionsHelper.UseItem(this, itemID);
        }
    }

    if attempted {
        if activated {
            this.IconicCyberwareActivated();
        } else {
            let audioEvent = new SoundPlayEvent();
            audioEvent.soundName = n"ui_grenade_empty";
            this.QueueEvent(audioEvent);
        }

        let dpadAction = new DPADActionPerformed();
        dpadAction.action = EHotkey.LBRB;
        dpadAction.state = EUIActionState.COMPLETED;
        dpadAction.successful = activated;
        GameInstance.GetUISystem(this.GetGame()).QueueEvent(dpadAction);
    }
}

// Birden fazla zaman yavaşlatma etkisi aynı anda aktifken erken temizlenmesini engelle.
@wrapMethod(PlayerPuppet)
protected cb func OnCleanUpTimeDilationEvent(evt: ref<CleanUpTimeDilationEvent>) -> Bool {
    let timeSystem = GameInstance.GetTimeSystem(this.GetGame());
    if !timeSystem.IsTimeDilationActive() {
        wrappedMethod(evt);
    }
}
