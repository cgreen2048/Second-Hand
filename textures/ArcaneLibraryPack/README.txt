ARCANE LIBRARY PACK
===================

Build a candlelit wizard's library: towering bookshelves, cold blue stone, floating rune-carved slabs and glowing arcane circles, made for moody scenes with bloom.


QUICK START (DOWNLOAD & INSTALL)
--------------------------------
1. Unzip ArcaneLibraryPack.zip anywhere. Keep the folder structure: the meshes find
   their textures through ../../Textures/.
2. Pick your engine:
   Unity   : Drag the Meshes/FBX and Textures folders into your project's
             Assets folder, then follow "Unity" under ENGINE SETUP.
   Unreal  : Content Browser > Import > select the FBX files, then import the
             Textures folder. See "Unreal Engine" below.
   Godot 4 : Copy Meshes/GLB/ArcaneLibraryPack.glb into your project. It imports with
             materials ready to use.
   Blender : Open Blender/ArcaneLibraryPack.blend. To use pieces in other files, add
             the Blender folder in Preferences > File Paths > Asset Libraries.
3. Drag the pieces into your scene.


FOLDERS
-------
Meshes/FBX/   One FBX per asset, with simple collision (UCX_*). Unity / Unreal.
Meshes/GLB/   ArcaneLibraryPack.glb: every asset in one file, textures embedded.
Textures/     One folder per material.
Blender/      ArcaneLibraryPack.blend (Blender 5.3)
                Scene "Assets" : every asset laid out, with lights and cameras
                Scene "Demo"   : example scene built from the pack
              Assets are marked for the Asset Browser (catalog "Arcane Library Pack");
              keep blender_assets.cats.txt next to the .blend.
Previews/     Store images, wireframe and texture sheet.


ASSETS                              Tris   Size (m, W x D x H)   Materials
------
Architecture
  SM_Wall_Stone_4m                   30    4.0 x 0.8 x  5.2   Stone
  SM_Pillar_Stone                    38    1.1 x 1.1 x  5.2   Stone
  SM_Floor_Flagstone_4m              10    4.0 x 4.0 x  0.2   Flagstone
  SM_Stairs_Stone                   100    1.6 x 3.5 x  2.5   Stone
Furniture
  SM_Bookshelf_Tall                 160    2.1 x 0.6 x  4.1   Wood Trim Books
  SM_Bookshelf_Short                112    2.1 x 0.6 x  2.1   Wood Trim Books
  SM_Desk_Reading                   164    1.6 x 0.8 x  1.1   Wood Trim
Magic
  SM_Rune_Circle                   1632    5.0 x 5.0 x  0.0   Trim
  SM_Floating_Slab                  288    3.0 x 1.4 x  0.4   Stone Trim
Props
  SM_Chain_Hanging_3m               908    0.2 x 0.2 x  2.9   Trim
  SM_Lantern_Iron                   242    0.4 x 0.4 x  1.1   Trim
  SM_Candles_Cluster                280    0.5 x 0.6 x  0.5   Trim

12 assets, 3,964 triangles in total. All meshes are triangulated, flat
shaded, real-world scale (1 unit = 1 m), pivot at ground level (or at the
hanging point for hanging pieces), front facing -Y in Blender.
No rigging or animation.


USING THE PIECES
----------------
- Walls and floor tiles are 4 m wide and snap on a 4 m grid. Walls run along X.
- Bookshelf book rows line up with the shelves (every 0.5 m).
- SM_Rune_Circle lies flat; rotate it 90 degrees on X to stand it upright.
- SM_Floating_Slab's pivot is its centre, so it can hover at any height.
- SM_Chain_Hanging_3m's pivot is the top mount; it hangs down 3 m.
- The rune circle and chains have no collision (decoration).


MATERIALS & TEXTURES
--------------------
Tiling materials (1024 x 1024, one tile = 2 x 2 m):
  M_Arcane_Stone  M_Arcane_Flagstone  M_Arcane_Wood  M_Arcane_Books
  Files per material:
    _BaseColor.png           sRGB
    _Normal.png              Linear, OpenGL (Y+): Unity, Godot, Blender
    _Normal_DirectX.png      Linear, DirectX (Y-): Unreal
    _ORM.png                 Linear, R = AO, G = Roughness, B = Metallic
    _MetallicSmoothness.png  Linear, Unity (RGB = Metallic, A = Smoothness)


Colour-sheet material M_Arcane_Trim (256 x 256): iron, brass, gold, candle wax and flames, glowing runes, lantern glass, parchment and leather.
  _BaseColor, _ORM, _MetallicSmoothness, _Emissive (sRGB). No normal map.


ENGINE SETUP
------------
Unity (URP / HDRP / Built-in)
  Per material: Base Map = BaseColor, Normal Map = Normal, Metallic =
  MetallicSmoothness (Source: Metallic Alpha), Occlusion = ORM. Where an
  Emissive map exists, enable Emission with it (intensity 2-5). UCX_* objects
  are collision: remove their renderer and use them as convex Mesh Colliders.

Unreal Engine
  Import the FBX files (UCX_* become simple collision automatically) and the
  textures. Use Normal_DirectX; set ORM and MetallicSmoothness to "Masks",
  sRGB off. Wire ORM R/G/B to AO / Roughness / Metallic and Emissive x 3 to
  Emissive Color.

Godot 4
  Drop Meshes/GLB/ArcaneLibraryPack.glb into the project. Materials and emission come
  in automatically; each asset is its own node.


LIGHTING TIP
------------
Glowing parts are emissive. For them to light their surroundings, add small
point lights next to them; the .blend scenes show ready-made placements.


LICENSE
-------
See the license terms of the marketplace you purchased this pack from.
