package client.hexven;

import client.hexven.gui.ClickGuiScreen;
import client.hexven.render.EspRenderer;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.fabricmc.fabric.api.client.keybinding.v1.KeyBindingHelper;
import net.fabricmc.fabric.api.client.rendering.v1.world.WorldRenderEvents;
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
                client.setScreen(new ClickGuiScreen());
            }
        });

        WorldRenderEvents.BEFORE_DEBUG_RENDER.register(context -> EspRenderer.render());

        System.out.println("[Hexven] Initialized. Right Shift opens the ClickGUI.");
    }
}
