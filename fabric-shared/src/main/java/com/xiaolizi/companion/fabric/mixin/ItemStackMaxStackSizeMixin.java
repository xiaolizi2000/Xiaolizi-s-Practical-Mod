package com.xiaolizi.companion.fabric.mixin;

import com.xiaolizi.companion.CompanionConfig;
import net.minecraft.world.item.ItemStack;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

@Mixin(ItemStack.class)
public abstract class ItemStackMaxStackSizeMixin {
    @Inject(method = "getMaxStackSize", at = @At("RETURN"), cancellable = true)
    private void xiaolizi$configuredStackLimit(CallbackInfoReturnable<Integer> callback) {
        ItemStack stack = (ItemStack) (Object) this;
        if (callback.getReturnValue() > 1 && !stack.isDamageableItem()) {
            callback.setReturnValue(CompanionConfig.stackLimit());
        }
    }
}
