package client.hexven;

import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.minecraft.client.MinecraftClient;

public final class HexvenClient implements ClientModInitializer {
    private static boolean wasInSingleplayer;

    @Override
    public void onInitializeClient() {
        System.out.println("[Hexven] Client initialized.");

        ClientTickEvents.END_CLIENT_TICK.register(HexvenClient::onClientTick);
    }

    private static void onClientTick(MinecraftClient client) {
        boolean inSingleplayer =
                client.world != null
                && client.player != null
                && client.isInSingleplayer();

        if (inSingleplayer != wasInSingleplayer) {
            wasInSingleplayer = inSingleplayer;
            System.out.println(
                    inSingleplayer
                            ? "[Hexven] Singleplayer session detected."
                            : "[Hexven] No singleplayer session."
            );
        }

        // Client modules can be registered and ticked here.
        // Keep any local-world-only features behind the session check.
        if (!inSingleplayer) {
            return;
        }
    }
}
