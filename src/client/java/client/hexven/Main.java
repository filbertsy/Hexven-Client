package client.hexven;

import client.hexven.gui.ClickGuiScreen;
import client.hexven.module.EspModule;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.fabricmc.fabric.api.client.keybinding.v1.KeyBindingHelper;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.option.KeyBinding;
import net.minecraft.client.util.InputUtil;
import net.minecraft.util.Identifier;
import org.lwjgl.glfw.GLFW;

public final class Main implements ClientModInitializer {
    private static KeyBinding clickGuiKey;

    @Override
    public void onInitializeClient() {
        KeyBinding.Category hexvenCategory =
                KeyBinding.Category.create(Identifier.of("hexven", "main"));

        clickGuiKey = KeyBindingHelper.registerKeyBinding(new KeyBinding(
                "key.hexven.clickgui",
                InputUtil.Type.KEYSYM,
                GLFW.GLFW_KEY_RIGHT_SHIFT,
                hexvenCategory
        ));

        ClientTickEvents.END_CLIENT_TICK.register(client -> {
            while (clickGuiKey.wasPressed()) {
                if (isAllowed(client)) {
                    client.setScreen(new ClickGuiScreen());
                }
            }
            EspModule.tick(client);
        });

        System.out.println("[Hexven] Initialized. Right Shift opens the ClickGUI.");
    }

    /**
     * Deliberately simple client-side singleplayer gate.
     * This is a convenience restriction, not a security boundary.
     */
    public static boolean isAllowed(MinecraftClient client) {
        return client != null
                && client.world != null
                && client.player != null
                && client.isInSingleplayer();
    }
}
