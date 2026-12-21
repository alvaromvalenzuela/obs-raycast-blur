**English** · [Español](README.es.md)

# OBS Raycast Blur for Windows

This OBS Studio filter blurs Raycast search results in your recordings, streams, and OBS preview. You can still read the results on your desktop. By default, viewers can see what you type in the search bar.

## Demo

https://github.com/user-attachments/assets/9d6589b4-8845-484d-acf2-6b7c71e0b26e

## Installation

1. Save `raycast.lua` and `raycast.effect` together in a permanent folder.
2. In OBS, open **Tools → Scripts**, click **+**, and select `raycast.lua`.
3. Right-click the **Display Capture** source for the monitor where you use Raycast and open **Filters**. Under **Effect Filters**, add **Raycast Privacy**. Place it before any filters that crop or resize the image. You can still move or scale the source in your scene.
4. For the primary monitor, leave **Monitor X Origin (physical pixels)** and **Monitor Y Origin (physical pixels)** at zero. For another monitor, enter its position in physical pixels on the Windows desktop. The OBS log lists `pos={x, y}` next to each monitor name. Add the filter to each separate Display Capture source you want to protect.

## Adjust and test the blur

Open Raycast and try a sample search while watching the OBS preview.

- **Visible Header Height (px at 100% scaling)** controls how much of the window stays visible above the blur. Start with the default of 56 pixels at 100% display scaling. Increase it if the blur cuts into the search bar. Set it to zero to blur your query too.
- **Blur Radius (px at 100% scaling)** sets the strength of the blur. Increase it if you can still read the results.

Make a test recording with sample data. Open Raycast, change the query, and close it several times. Review the transitions frame by frame. The filter keeps the blur in place for about 150 ms after Raycast closes to cover delayed frames. Window detection and screen capture run independently, so some frames may show readable content, especially when the window opens or moves.

The filter is designed for SDR display capture on 64-bit Windows. It tracks the on-screen bounds of visible `Raycast.exe` windows. How much the blur obscures depends on the size and contrast of the content.

## Contributions and support

This project is provided as-is for personal and public use. External contributions, feature requests and support inquiries are not currently accepted.
