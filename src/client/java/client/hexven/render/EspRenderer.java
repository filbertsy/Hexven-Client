package client.hexven.render;

import net.fabricmc.fabric.api.client.rendering.v1.world.WorldRenderContext;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.render.RenderLayers;
import net.minecraft.client.render.VertexConsumer;
import net.minecraft.client.render.VertexRendering;
import net.minecraft.entity.Entity;
import net.minecraft.entity.ItemEntity;
import net.minecraft.entity.mob.MobEntity;
import net.minecraft.entity.player.PlayerEntity;
import net.minecraft.util.math.Box;
import net.minecraft.util.math.Vec3d;
import net.minecraft.util.shape.VoxelShapes;

/**
 * Custom entity bounding-box ESP using Minecraft's 1.21.11 render pipeline.
 */
public final class EspRenderer {
    private static final int COLOR = 0xE62DD2E1;
    private static final float LINE_WIDTH = 2.0F;

    private EspRenderer() {}

    public static void render(WorldRenderContext context) {
        MinecraftClient client = MinecraftClient.getInstance();
        if (!EspModuleState.isReady(client) || context.consumers() == null) return;

        Vec3d camera = client.gameRenderer.getCamera().getCameraPos();
        VertexConsumer vertices = context.consumers().getBuffer(RenderLayers.linesTranslucent());

        for (Entity entity : client.world.getEntities()) {
            if (entity == client.player || entity.isRemoved()) continue;
            if (client.player.squaredDistanceTo(entity) > EspModuleState.radiusSquared()) continue;

            boolean selected =
                    (EspModuleState.players() && entity instanceof PlayerEntity)
                    || (EspModuleState.mobs() && entity instanceof MobEntity)
                    || (EspModuleState.items() && entity instanceof ItemEntity);

            if (!selected) continue;

            Box box = entity.getBoundingBox();
            double width = box.maxX - box.minX;
            double height = box.maxY - box.minY;
            double depth = box.maxZ - box.minZ;

            VertexRendering.drawOutline(
                    context.matrices(),
                    vertices,
                    VoxelShapes.cuboid(0.0, 0.0, 0.0, width, height, depth),
                    box.minX - camera.x,
                    box.minY - camera.y,
                    box.minZ - camera.z,
                    COLOR,
                    LINE_WIDTH
            );
        }
    }

    public static void clear() {
        // No entity state is modified by the custom renderer.
    }
}
