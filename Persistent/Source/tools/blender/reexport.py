"""Use studio.py mesh.py+audit.py+reexport.py to re-export all existing collections.
No mesh reconstruction. Selection and transforms are restored after each GLB.
"""
for folder,ident in inventory:
    export_one(ident,folder)
print('Exported',len(inventory),'GLB files')
