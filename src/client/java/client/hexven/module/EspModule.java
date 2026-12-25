package client.hexven.module;

import client.hexven.render.EspRenderer;
import net.minecraft.client.MinecraftClient;

public final class EspModule {
    private static boolean enabled;
    private static boolean players = true;
    private static boolean mobs = true;
    private static boolean items;
    private static double radius = 128.0;

    private EspModule() {}

    public static boolean isEnabled() { return enabled; }
    public static void setEnabled(boolean value) {
        enabled = value;
        if (!enabled) EspRenderer.clear();
    }
    public static boolean showsPlayers() { return players; }
    public static void setPlayers(boolean value) { players = value; }
    public static boolean showsMobs() { return mobs; }
    public static void setMobs(boolean value) { mobs = value; }
    public static boolean showsItems() { return items; }
    public static void setItems(boolean value) { items = value; }
    public static double getRadius() { return radius; }
    public static void setRadius(double value) {
        radius = Math.max(64.0, Math.min(5248.0, value));
    }

    public static void tick(MinecraftClient client) {
        if (!enabled || client == null || client.world == null || client.player == null) {
            EspRenderer.clear();
            return;
        }
        EspRenderer.render(client, radius, players, mobs, items);
    }
}
