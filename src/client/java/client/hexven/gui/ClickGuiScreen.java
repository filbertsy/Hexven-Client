package client.hexven.gui;

import client.hexven.module.EspModule;
import net.minecraft.client.gui.DrawContext;
import net.minecraft.client.gui.screen.Screen;
import net.minecraft.text.Text;
import org.lwjgl.glfw.GLFW;

public final class ClickGuiScreen extends Screen {
    private static final int PANEL_WIDTH = 270;
    private static final int PANEL_HEIGHT = 174;

    private int left;
    private int top;

    public ClickGuiScreen() {
        super(Text.literal("Hexven"));
    }

    @Override
    protected void init() {
        left = (width - PANEL_WIDTH) / 2;
        top = (height - PANEL_HEIGHT) / 2;
    }

    @Override
    public void render(DrawContext context, int mouseX, int mouseY, float delta) {
        context.fill(0, 0, width, height, 0x55000000);

        int right = left + PANEL_WIDTH;
        int bottom = top + PANEL_HEIGHT;

        // Compact dark panel with a narrow cyan accent.
        context.fill(left, top, right, bottom, 0xF20B101A);
        context.fill(left, top, right, top + 27, 0xFF111D2B);
        context.fill(left, top, left + 3, bottom, 0xFF22C7D9);
        context.fill(left + 3, top + 27, left + 77, bottom, 0xFF0D1521);
        context.fill(left + 77, top + 27, left + 78, bottom, 0xFF263344);

        context.drawTextWithShadow(textRenderer, Text.literal("HEXVEN"), left + 12, top + 9, 0xFFECF7FF);
        context.drawTextWithShadow(textRenderer, Text.literal("1.0.0  /  SINGLEPLAYER"), right - 124, top + 10, 0xFF8295A8);

        context.drawText(textRenderer, Text.literal("RENDER"), left + 12, top + 40, 0xFF22C7D9, false);
        context.fill(left + 7, top + 34, left + 71, top + 53, 0xFF172638);
        context.drawText(textRenderer, Text.literal("Render"), left + 15, top + 39, 0xFFE4EDF5, false);

        int contentX = left + 91;
        int contentRight = right - 12;

        context.drawTextWithShadow(textRenderer, Text.literal("ESP"), contentX, top + 39, 0xFFF0F6FC);
        drawToggle(context, contentRight - 37, top + 35, EspModule.isEnabled());

        context.drawText(textRenderer, Text.literal("Entity outline"), contentX, top + 58, 0xFF91A3B6, false);

        drawOption(context, contentX, top + 80, "Players", EspModule.showsPlayers());
        drawOption(context, contentX + 82, top + 80, "Mobs", EspModule.showsMobs());
        drawOption(context, contentX + 151, top + 80, "Items", EspModule.showsItems());

        context.drawText(textRenderer, Text.literal("Radius"), contentX, top + 111, 0xFF91A3B6, false);
        context.drawTextWithShadow(
                textRenderer,
                Text.literal((int) EspModule.getRadius() + " blocks"),
                contentRight - 76,
                top + 111,
                0xFFE4EDF5
        );

        drawButton(context, contentRight - 76, top + 132, 28, 19, "-");
        drawButton(context, contentRight - 43, top + 132, 28, 19, "+");

        context.drawText(textRenderer, Text.literal("Right Shift  •  close"), left + 12, bottom - 14, 0xFF71869B, false);
        super.render(context, mouseX, mouseY, delta);
    }

    private void drawToggle(DrawContext context, int x, int y, boolean active) {
        int color = active ? 0xFF176B73 : 0xFF344253;
        context.fill(x, y, x + 36, y + 15, color);
        int knobX = active ? x + 22 : x + 3;
        context.fill(knobX, y + 3, knobX + 11, y + 12, 0xFFEAF7FA);
    }

    private void drawOption(DrawContext context, int x, int y, String label, boolean active) {
        context.fill(x, y, x + 75, y + 19, active ? 0xFF173B43 : 0xFF17212E);
        context.drawText(textRenderer, Text.literal((active ? "✓ " : "○ ") + label),
                x + 5, y + 6, active ? 0xFF9BEAF0 : 0xFF8798AA, false);
    }

    private void drawButton(DrawContext context, int x, int y, int w, int h, String label) {
        context.fill(x, y, x + w, y + h, 0xFF1C2A3A);
        context.drawCenteredTextWithShadow(textRenderer, Text.literal(label), x + w / 2, y + 5, 0xFFEAF4FC);
    }

    @Override
    public boolean mouseClicked(double mouseX, double mouseY, int button) {
        if (button != 0) {
            return super.mouseClicked(mouseX, mouseY, button);
        }

        int contentX = left + 91;
        int contentRight = left + PANEL_WIDTH - 12;

        if (inside(mouseX, mouseY, contentRight - 39, top + 33, 40, 19)) {
            EspModule.setEnabled(!EspModule.isEnabled());
            return true;
        }

        if (inside(mouseX, mouseY, contentX, top + 78, 75, 22)) {
            EspModule.setPlayers(!EspModule.showsPlayers());
            return true;
        }
        if (inside(mouseX, mouseY, contentX + 82, top + 78, 75, 22)) {
            EspModule.setMobs(!EspModule.showsMobs());
            return true;
        }
        if (inside(mouseX, mouseY, contentX + 151, top + 78, 75, 22)) {
            EspModule.setItems(!EspModule.showsItems());
            return true;
        }

        if (inside(mouseX, mouseY, contentRight - 76, top + 132, 28, 20)) {
            EspModule.setRadius(EspModule.getRadius() - 64);
            return true;
        }
        if (inside(mouseX, mouseY, contentRight - 43, top + 132, 28, 20)) {
            EspModule.setRadius(EspModule.getRadius() + 64);
            return true;
        }

        return super.mouseClicked(mouseX, mouseY, button);
    }

    private boolean inside(double mouseX, double mouseY, int x, int y, int w, int h) {
        return mouseX >= x && mouseX <= x + w && mouseY >= y && mouseY <= y + h;
    }

    @Override
    public boolean keyPressed(int keyCode, int scanCode, int modifiers) {
        if (keyCode == GLFW.GLFW_KEY_ESCAPE || keyCode == GLFW.GLFW_KEY_RIGHT_SHIFT) {
            close();
            return true;
        }
        return super.keyPressed(keyCode, scanCode, modifiers);
    }

    @Override
    public void close() {
        if (client != null) {
            client.setScreen(null);
        }
    }

    @Override
    public boolean shouldPause() {
        return false;
    }
}
