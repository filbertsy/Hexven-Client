package client.hexven.module;

import client.hexven.Main;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.Entity;
import net.minecraft.entity.mob.MobEntity;
import net.minecraft.entity.player.PlayerEntity;
import net.minecraft.entity.ItemEntity;

import java.util.Collections;
import java.util.IdentityHashMap;
import java.util.Set;

public final class EspModule {
    private static boolean enabled;
    private static boolean players = true;
    private static boolean mobs = true;
    private static boolean items;
    private static double radius = 128.0;

    // Only entities that this module changed are restored when ESP is disabled.
    private static final Set<Entity> changedEntities =
            Collections.newSetFromMap(new IdentityHashMap<>());

    private EspModule() {}

    public static boolean isEnabled() {
        return enabled;
    }

    public static void setEnabled(boolean value) {
        enabled = value;
    }

    public static boolean showsPlayers() {
        return players;
    }

    public static void setPlayers(boolean value) {
        players = value;
    }

    public static boolean showsMobs() {
        return mobs;
    }

    public static void setMobs(boolean value) {
        mobs = value;
    }

    public static boolean showsItems() {
        return items;
    }

    public static void setItems(boolean value) {
        items = value;
    }

    public static double getRadius() {
        return radius;
    }

    public static void setRadius(double value) {
        radius = Math.max(64.0, Math.min(5248.0, value));
    }

    public static void tick(MinecraftClient client) {
        if (!Main.isAllowed(client) || !enabled) {
            restoreOutlines();
            return;
        }

        Set<Entity> shouldGlow =
                Collections.newSetFromMap(new IdentityHashMap<>());

        for (Entity entity : client.world.getEntities()) {
            if (entity == client.player || entity.isRemoved()) {
                continue;
            }

            if (client.player.squaredDistanceTo(entity) > radius * radius) {
                continue;
            }

            boolean target =
                    (players && entity instanceof PlayerEntity)
                    || (mobs && entity instanceof MobEntity)
                    || (items && entity instanceof ItemEntity);

            if (!target) {
                continue;
            }

            shouldGlow.add(entity);

            // Preserve entities that were already glowing before ESP touched them.
            if (!entity.isGlowing()) {
                entity.setGlowing(true);
                changedEntities.add(entity);
            }
        }

        changedEntities.removeIf(entity -> {
            if (shouldGlow.contains(entity)) {
                return false;
            }

            if (entity.isGlowing()) {
                entity.setGlowing(false);
            }
            return true;
        });
    }

    private static void restoreOutlines() {
        for (Entity entity : changedEntities) {
            if (entity.isGlowing()) {
                entity.setGlowing(false);
            }
        }
        changedEntities.clear();
    }
}
