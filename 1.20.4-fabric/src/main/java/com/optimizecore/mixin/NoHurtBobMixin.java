package com.optimizecore.mixin;

import com.mojang.blaze3d.vertex.PoseStack;
import net.minecraft.client.renderer.GameRenderer;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(GameRenderer.class)
public abstract class NoHurtBobMixin {
    @Inject(method = "method_3198", remap = false, at = @At("HEAD"), cancellable = true, require = 0)
    private void optimizecore$noHurtBob(PoseStack pose, float partialTick, CallbackInfo ci) { ci.cancel(); }
}
