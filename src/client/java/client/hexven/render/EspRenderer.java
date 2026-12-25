package client.hexven.render;

import com.mojang.blaze3d.systems.RenderSystem;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.render.BufferBuilder;
import net.minecraft.client.render.BufferRenderer;
import net.minecraft.client.render.GameRenderer;
import net.minecraft.client.render.Tessellator;
import net.minecraft.client.render.VertexFormat;
import net.minecraft.client.render.VertexFormats;
import net.minecraft.entity.Entity;
import net.minecraft.entity.ItemEntity;
import net.minecraft.entity.mob.MobEntity;
import net.minecraft.entity.player.PlayerEntity;
import net.minecraft.util.math.Box;
import net.minecraft.util.math.Vec3d;

/**
 * Draws custom entity bounding boxes in the world.
 * Depth testing is disabled only for this short render pass, so boxes
 * remain visible when entities are behind blocks.
 */
public final class EspRenderer {
    private static final int RED = 45;
    private static final int GREEN = 210;
    private static final int BLUE = 225;
    private static final int ALPHA = 230;

    private EspRenderer() {}

    public static void render() {
        MinecraftClient client = MinecraftClient.getInstance();
        if (!EspModuleState.isReady(client)) return;

        Vec3d camera = client.gameRenderer.getCamera().getPos();
        BufferBuilder buffer = Tessellator.getInstance().begin(
                VertexFormat.DrawMode.LINES,
                VertexFormats.LINES
        );

        boolean hasLines = false;

        for (Entity entity : client.world.getEntities()) {
            if (entity == client.player || entity.isRemoved()) continue;
            if (client.player.squaredDistanceTo(entity) > EspModuleState.radiusSquared()) continue;

            boolean selected =
                    (EspModuleState.players() && entity instanceof PlayerEntity)
                    || (EspModuleState.mobs() && entity instanceof MobEntity)
                    || (EspModuleState.items() && entity instanceof ItemEntity);

            if (!selected) continue;

            Box box = entity.getBoundingBox().offset(-camera.x, -camera.y, -camera.z);
            drawBox(buffer, box);
            hasLines = true;
        }

        if (!hasLines) {\n            buffer.end();\n            return;\n        }

        RenderSystem.enableBlend();
        RenderSystem.defaultBlendFunc();
        RenderSystem.disableDepthTest();
        RenderSystem.depthMask(false);

        try {
            RenderSystem.setShader(GameRenderer::getRenderTypeLinesProgram);
            BufferRenderer.drawWithGlobalProgram(buffer.end());
        } finally {
            RenderSystem.depthMask(true);
            RenderSystem.enableDepthTest();
            RenderSystem.disableBlend();
        }
    }

    private static void drawBox(BufferBuilder out, Box box) {
        double x1 = box.minX, y1 = box.minY, z1 = box.minZ;
        double x2 = box.maxX, y2 = box.maxY, z2 = box.maxZ;

        // Bottom rectangle
        line(out, x1, y1, z1, x2, y1, z1);
        line(out, x2, y1, z1, x2, y1, z2);
        line(out, x2, y1, z2, x1, y1, z2);
        line(out, x1, y1, z2, x1, y1, z1);

        // Top rectangle
        line(out, x1, y2, z1, x2, y2, z1);
        line(out, x2, y2, z1, x2, y2, z2);
        line(out, x2, y2, z2, x1, y2, z2);
        line(out, x1, y2, z2, x1, y2, z1);

        // Vertical edges
        line(out, x1, y1, z1, x1, y2, z1);
        line(out, x2, y1, z1, x2, y2, z1);
        line(out, x2, y1, z2, x2, y2, z2);
        line(out, x1, y1, z2, x1, y2, z2);
    }

    private static void line(BufferBuilder out,
                             double x1, double y1, double z1,
                             double x2, double y2, double z2) {
        float dx = (float) (x2 - x1);
        float dy = (float) (y2 - y1);
        float dz = (float) (z2 - z1);
        float length = (float) Math.sqrt(dx * dx + dy * dy + dz * dz);
        if (length < 1.0E-5f) return;

        float nx = dx / length;
        float ny = dy / length;
        float nz = dz / length;

        out.vertex((float) x1, (float) y1, (float) z1)
                .color(RED, GREEN, BLUE, ALPHA)
                .normal(nx, ny, nz);
        out.vertex((float) x2, (float) y2, (float) z2)
                .color(RED, GREEN, BLUE, ALPHA)
                .normal(nx, ny, nz);
    }

    public static void clear() {
        // The custom renderer does not change entity state.
    }
}
