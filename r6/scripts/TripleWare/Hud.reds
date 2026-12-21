// HUD'da tek OS simgesi yerine Cyberdeck / Sandevistan / Berserk için ayrı simgeler göster.
@wrapMethod(HotkeysWidgetController)
protected cb func OnInitialize() -> Bool {
    wrappedMethod();

    this.DW_SpawnOSSlots();
}

@addMethod(HotkeysWidgetController)
protected func DW_SpawnOSSlots() {
    let container = inkWidgetRef.Get(this.m_dpadHintsPanel) as inkCompoundWidget;

    let cyberwarePos = 0;
    let cyberwareWidget: wref<inkWidget>;
    let numWidgets = container.GetNumChildren();
    while cyberwarePos < numWidgets {
        cyberwareWidget = container.GetWidgetByIndex(cyberwarePos);
        if Equals(cyberwareWidget.GetName(), n"cyberware") {
            break;
        }
        cyberwarePos += 1;
    }

    if cyberwarePos >= numWidgets {
        return;
    }

    let cyberwares = [cyberwareWidget];
    ArrayPush(cyberwares, this.SpawnFromLocal(container, n"cyberware"));
    ArrayPush(cyberwares, this.SpawnFromLocal(container, n"cyberware"));

    // Widget adı, ChargedHotkeyItemCyberwareController'da aranan etiket olarak kullanılır
    let cyberwareTypes = [n"Cyberdeck", n"Sandevistan", n"Berserk"];
    let i = 0;
    while i < ArraySize(cyberwareTypes) {
        cyberwares[i].SetName(cyberwareTypes[i]);
        if i >= 1 {
            container.ReorderChild(cyberwares[i], cyberwarePos + i);
        }
        i += 1;
    }
}

@addField(ChargedHotkeyItemCyberwareController)
private let m_dwControllingDeviceCallback: ref<CallbackHandle>;

// Drone/kamera kontrol edilirken (görevlerde) OS simgelerini gizle.
@addMethod(ChargedHotkeyItemCyberwareController)
private func DW_IsHiddenByGameplay() -> Bool {
    let player = this.GetPlayerControlledObject() as PlayerPuppet;
    if !IsDefined(player) {
        return false;
    }

    let psmBlackboard = player.GetPlayerStateMachineBlackboard();
    if !IsDefined(psmBlackboard) {
        return false;
    }

    if !IsDefined(this.m_dwControllingDeviceCallback) {
        this.m_dwControllingDeviceCallback = psmBlackboard.RegisterListenerBool(
            GetAllBlackboardDefs().PlayerStateMachine.IsControllingDevice, this, n"DW_OnControllingDeviceChanged");
    }

    return psmBlackboard.GetBool(GetAllBlackboardDefs().PlayerStateMachine.IsControllingDevice)
        || player.IsJohnnyReplacer();
}

@addMethod(ChargedHotkeyItemCyberwareController)
protected cb func DW_OnControllingDeviceChanged(value: Bool) -> Bool {
    this.UpdateCurrentItem();
}

@addMethod(EquipmentSystemPlayerData)
public func DW_GetOSSlotIndex(itemID: ItemID) -> Int32 {
    let equipAreaIndex = this.GetEquipAreaIndex(gamedataEquipmentArea.SystemReplacementCW);
    if equipAreaIndex < 0 {
        return -1;
    }
    let numSlots = ArraySize(this.m_equipment.equipAreas[equipAreaIndex].equipSlots);
    let slotIndex = 0;
    while slotIndex < numSlots {
        if this.m_equipment.equipAreas[equipAreaIndex].equipSlots[slotIndex].itemID == itemID {
            return slotIndex;
        }
        slotIndex += 1;
    }
    return -1;
}

// Simgenin altındaki tüm tuş ipuçlarını (klavye + kumanda, inkInputDisplayController) topla.
@addMethod(ChargedHotkeyItemCyberwareController)
private func DW_CollectInputDisplays(widget: wref<inkWidget>, out result: array<wref<inkInputDisplayController>>) {
    if !IsDefined(widget) {
        return;
    }

    for controller in widget.GetControllers() {
        let inputDisplay = controller as inkInputDisplayController;
        if IsDefined(inputDisplay) {
            ArrayPush(result, inputDisplay);
        }
    }

    let compound = widget as inkCompoundWidget;
    if IsDefined(compound) {
        let i = 0;
        let numChildren = compound.GetNumChildren();
        while i < numChildren {
            this.DW_CollectInputDisplays(compound.GetWidgetByIndex(i), result);
            i += 1;
        }
    }
}

// Simgede, eşyanın takılı olduğu yuvanın tuşunu göster (1. yuva: normal tuş, 2.: DW_SecondOS, 3.: TW_ThirdOS).
@addMethod(ChargedHotkeyItemCyberwareController)
private func DW_UpdateButtonHint(playerData: ref<EquipmentSystemPlayerData>, itemID: ItemID) {
    let hints: array<wref<inkInputDisplayController>>;
    this.DW_CollectInputDisplays(this.GetRootWidget(), hints);

    let slotIndex = playerData.DW_GetOSSlotIndex(itemID);
    let action = n"IconicCyberware";
    if slotIndex == 1 {
        action = n"DW_SecondOS";
    } else if slotIndex == 2 {
        action = n"TW_ThirdOS";
    }

    for hint in hints {
        hint.SetInputAction(action);
    }
}

@replaceMethod(ChargedHotkeyItemCyberwareController)
protected func UpdateCurrentItem() {
    let cyberwareType = this.GetRootWidget().GetName();

    if this.DW_IsHiddenByGameplay() {
        this.GetRootWidget().SetVisible(false);
        return;
    }

    let playerData = this.m_equipmentSystem.GetPlayerData(this.GetPlayerControlledObject());
    // Cyberdeck simgesi aktif deck'i (Canto takılıysa Canto) gösterir
    let activeItemID = Equals(cyberwareType, n"Cyberdeck")
        ? playerData.TW_GetActiveCyberdeck()
        : playerData.DW_GetTaggedItem(gamedataEquipmentArea.SystemReplacementCW, cyberwareType);

    if ItemID.IsValid(activeItemID) {
        let previousItem = this.m_currentItem;

        this.m_currentItem = this.m_inventoryManager.GetInventoryItemDataFromItemID(activeItemID);
        this.m_currentItem.Quantity = 0;

        this.m_hotkeyItemController.Setup(this.m_currentItem, ItemDisplayContext.DPAD_RADIAL);
        this.ResolveState();
        this.DW_UpdateButtonHint(playerData, activeItemID);

        if previousItem.ID != this.m_currentItem.ID {
            this.UpdateStatListener();
            this.UpdateChargeValue(
                this.GetStatPoolCurrentValue(this.m_currentStatPoolType, true),
                this.GetStatPoolMaxPoints(this.m_currentStatPoolType) / 100.00,
                false
            );
        }

        switch this.GetItemType(this.m_currentItem.ID, n"None") {
            case this.c_cyberdeckKey:
                this.GetRootWidget().SetVisible(this.IsCyberdeckOverloadPerkPresent());
                break;
            case this.c_sandevistanKey:
                this.UpdateSandevistanVisibility();
                break;
            case this.c_berserkKey:
                this.GetRootWidget().SetVisible(Equals(PlayerPuppet.GetCurrentVehicleState(this.GetPlayer()), gamePSMVehicle.Default));
                break;
            case this.c_capacityBoosterKey:
                this.GetRootWidget().SetVisible(false);
                break;
            default:
                this.GetRootWidget().SetVisible(true);
        }
    } else {
        this.m_currentItem = this.m_inventoryManager.GetInventoryItemDataFromItemID(ItemID.None());
        this.m_hotkeyItemController.Setup(this.m_currentItem, ItemDisplayContext.DPAD_RADIAL);
        this.GetRootWidget().SetVisible(false);
    }
}
