-- Studio Command Bar, on a PRIVATE local test place, select exactly one rig Model.
-- Read-only. Copy Output JSON to an inventory file; never uploads or edits rig.
local Selection = game:GetService("Selection")
local HttpService = game:GetService("HttpService")
local selected = Selection:Get()
assert(#selected == 1 and selected[1]:IsA("Model"), "Select one rig Model")
local rig = selected[1]
local h = rig:FindFirstChildOfClass("Humanoid")
assert(h and h.RigType == Enum.HumanoidRigType.R15, "BLOCKED: selected model is not Humanoid R15")
local motors, parts, bones = {}, {}, {}
for _, o in ipairs(rig:GetDescendants()) do
    if o:IsA("Motor6D") then
        table.insert(motors, {name=o.Name, path=o:GetFullName(),
            part0=o.Part0 and o.Part0.Name or "", part1=o.Part1 and o.Part1.Name or "",
            c0={o.C0:GetComponents()}, c1={o.C1:GetComponents()}})
    elseif o:IsA("BasePart") then
        table.insert(parts,{name=o.Name,path=o:GetFullName(),size={o.Size.X,o.Size.Y,o.Size.Z}})
    elseif o:IsA("Bone") then
        table.insert(bones,{name=o.Name,path=o:GetFullName(),parent=o.Parent.Name,cframe={o.CFrame:GetComponents()}})
    end
end
print("LC82_RIG_INVENTORY "..HttpService:JSONEncode({rig_type="R15",rig_name=rig.Name,
    motors=motors,parts=parts,bones=bones,animator_present=h:FindFirstChildOfClass("Animator")~=nil,
    note="Inventory only; project reviewer must approve exact Blender-to-Studio mapping."}))
