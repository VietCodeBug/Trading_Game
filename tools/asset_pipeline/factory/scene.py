"""Turn a Kit into Blender objects, with materials, UVs, textures and GLB export."""

from math import pi, radians

import bmesh
import bpy
import numpy as np

from .surfaces import MATERIALS, SIZE, maps, rgb


def _linear(h):
    c = rgb(h)
    return [*np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4).tolist(), 1.0]


def _image(name, pixels, data):
    img = bpy.data.images.new(name, SIZE, SIZE, alpha=False)
    # Set before writing: changing colour space later resets generated pixels.
    img.colorspace_settings.name = "Non-Color" if data else "sRGB"
    rgba = np.ones((SIZE, SIZE, 4), np.float32)
    rgba[..., :3] = pixels
    img.pixels.foreach_set(rgba.ravel())
    img.update()
    img.pack()
    return img


def _material(name):
    spec = MATERIALS[name]
    mat = bpy.data.materials.new(name.capitalize())
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    bsdf = nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = spec.get("rough", 0.6)
    bsdf.inputs["Metallic"].default_value = spec.get("metal", 0.0)
    if "texture" in spec:
        for key, pixels in maps(spec["texture"]).items():
            tex = nodes.new("ShaderNodeTexImage")
            tex.image = _image(f"{spec['texture']}_{key}", pixels, key != "base")
            if key == "base":
                links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
            elif key == "normal":
                bump = nodes.new("ShaderNodeNormalMap")
                bump.inputs["Strength"].default_value = spec["normal"]
                links.new(tex.outputs["Color"], bump.inputs["Color"])
                links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
            else:
                split = nodes.new("ShaderNodeSeparateColor")
                links.new(tex.outputs["Color"], split.inputs["Color"])
                links.new(split.outputs["Green"], bsdf.inputs["Roughness"])
                links.new(split.outputs["Blue"], bsdf.inputs["Metallic"])
    elif "color" in spec:
        bsdf.inputs["Base Color"].default_value = _linear(spec["color"])
        if "alpha" in spec:
            bsdf.inputs["Alpha"].default_value = spec["alpha"]
            mat.surface_render_method = "BLENDED"
        if "emit" in spec:
            bsdf.inputs["Emission Color"].default_value = _linear(spec["color"])
            bsdf.inputs["Emission Strength"].default_value = spec["emit"]
    else:
        tint = nodes.new("ShaderNodeVertexColor")
        tint.layer_name = "Tint"
        links.new(tint.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def realise(kit):
    """Create one object per part, Z-up, with its pivot as origin."""
    collection = bpy.data.collections.new("Asset")
    bpy.context.scene.collection.children.link(collection)
    materials, objects = {}, []
    for part in kit.parts.values():
        px, py, pz = part.pivot
        mesh = bpy.data.meshes.new(part.name)
        mesh.from_pydata([(x - px, pz - z, y - py) for x, y, z in part.verts], [], part.faces)
        slots = {}
        for name in part.mats:
            if name not in slots:
                slots[name] = len(slots)
                materials.setdefault(name, None)
                materials[name] = materials[name] or _material(name)
                mesh.materials.append(materials[name])
        # Adding a layer can move the others in memory, so look both up afterwards.
        mesh.uv_layers.new(name="UVMap")
        mesh.color_attributes.new("Tint", "BYTE_COLOR", "CORNER")
        uv, tint = mesh.uv_layers["UVMap"], mesh.color_attributes["Tint"]
        # from_pydata keeps face and corner order.
        for poly, face, mat, color in zip(mesh.polygons, part.faces, part.mats, part.colors):
            poly.material_index = slots[mat]
            value = [*rgb(color).tolist(), 1.0]
            for loop, coord in zip(poly.loop_indices, part.uvs(face, MATERIALS[mat]["tile"])):
                uv.data[loop].uv = coord
                tint.data[loop].color_srgb = value
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=bm.edges[:])
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        for face in bm.faces:
            face.smooth = True
        for edge in bm.edges:
            edge.smooth = edge.calc_face_angle(pi) < radians(38)
        bm.to_mesh(mesh)
        bm.free()
        mesh.validate()
        obj = bpy.data.objects.new(part.name, mesh)
        obj.location = (px, -pz, py)
        collection.objects.link(obj)
        objects.append(obj)
    bpy.context.view_layer.update()
    return objects


def export_glb(objects, path, meta):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(path), export_format="GLB", use_selection=True, export_yup=True,
        export_vertex_color="MATERIAL", export_cameras=False, export_lights=False, export_animations=False,
        export_copyright=f"{meta['license']['author']} - {meta['license']['status']}")
