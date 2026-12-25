package client.hexven.render;

import java.util.Collections;
import java.util.IdentityHashMap;
import java.util.Set;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.Entity;
import net.minecraft.entity.ItemEntity;
import net.minecraft.entity.mob.MobEntity;
import net.minecraft.entity.player.PlayerEntity;

/** Uses Minecraft's built-in outline renderer for the ESP effect. */
public final class EspRenderer {
    private static final Set<Entity> changedEntities =
            Collections.newSetFromMap(new IdentityHashMap<>());

    private EspRenderer() {}

    public static void render(MinecraftClient client, double radius,
                              boolean players, boolean mobs, boolean items) {
        if (client.world == null || client.player == null) {
            clear();
            return;
        }

        Set<Entity> targets = Collections.newSetFromMap(new IdentityHashMap<>());
        double radiusSquared = radius * radius;

        for (Entity entity : client.world.getEntities()) {
            if (entity == client.player || entity.isRemoved()
                    || client.player.squaredDistanceTo(entity) > radiusSquared) {
                continue;
            }

            boolean selected =
                    (players && entity instanceof PlayerEntity)
                    || (mobs && entity instanceof MobEntity)
                    || (items && entity instanceof ItemEntity);

            if (!selected) continue;

            targets.add(entity);
            if (!entity.isGlowing()) {
                entity.setGlowing(true);
                changedEntities.add(entity);
            }
        }

        changedEntities.removeIf(entity -> {
            if (targets.contains(entity)) return false;
            if (!entity.isRemoved() && entity.isGlowing()) entity.setGlowing(false);
            return true;
        });
    }

    public static void clear() {
        for (Entity entity : changedEntities) {
            if (!entity.isRemoved() && entity.isGlowing()) entity.setGlowing(false);
        }
        changedEntities.clear();
    }
}
