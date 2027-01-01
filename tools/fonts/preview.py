from PIL import Image, ImageDraw, ImageFont

image = Image.new("RGB", (1800, 1200), "#0C141E")
draw = ImageDraw.Draw(image)

def write(x, y, text, size, weight="Regular", color="#FFFFFF"):
    font = ImageFont.truetype(
        f"src/fonts/KinetiXSans-{weight}.ttf",
        size
    )

    draw.text((x, y), text, font=font, fill=color)

write(90, 55, "KinetiX Sans", 102, "Bold")
write(95, 190, "VELOCITY   /   TYPE SYSTEM   /   1.0",
      25, "Medium", "#30C5F4")

draw.line((90, 265, 1710, 265), fill="#344354", width=2)

write(90, 305, "ABCDEFGHIJKLMNOPQRSTUVWXYZ", 56, "Medium")
write(90, 400, "abcdefghijklmnopqrstuvwxyz", 56)
write(90, 495, "0123456789  .,:;!?  + - / % @ #", 52)

draw.line((90, 600, 1710, 600), fill="#344354", width=2)

write(90, 645, "Home     Library     Store     Settings",
      36, "Medium")

write(90, 730, "Recently played", 46, "SemiBold")

write(90, 815, "Your library is empty", 38, "Bold")

write(90, 895, "Recently played games will appear here.",
      30, "Regular", "#B5C2D0")

write(90, 975, "Open Library", 31, "SemiBold", "#30C5F4")

write(90, 1060, "9:41 PM     60 FPS     1280 × 720     87%",
      28, "Medium")

image.save("KinetiX-Sans-Preview.png")

print("Preview generated.")
