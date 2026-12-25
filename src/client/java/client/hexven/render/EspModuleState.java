package client.hexven.render;

import client.hexven.module.EspModule;
import net.minecraft.client.MinecraftClient;

/**
 * Small bridge that keeps the renderer independent of module internals.
 */
final class EspModuleState {
    private EspModuleState() {}

    static boolean isReady(MinecraftClient client) {
        return EspModule.isEnabled()
                && client != null
                && client.world != null
                && client.player != null;
    }

    static boolean players() { return EspModule.showsPlayers(); }
    static boolean mobs() { return EspModule.showsMobs(); }
    static boolean items() { return EspModule.showsItems(); }
    static double radiusSquared() {
        double radius = EspModule.getRadius();
        return radius * radius;
    }
}
