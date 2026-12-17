-- AOT ODM Studio Import Audit
-- Place in ServerScriptService as a Script and run in a test place.
-- Audits imported model structure only; it does not certify visual accuracy or fit.

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local ROOT_NAME = "AOT_ServerAssets"
local ODM_FOLDER_NAME = "ODM"

local function findODMFolder()
    local root = ServerStorage:FindFirstChild(ROOT_NAME)
    if not root then
        return nil, "Missing ServerStorage/" .. ROOT_NAME
    end
    local folder = root:FindFirstChild(ODM_FOLDER_NAME)
    if not folder then
        return nil, "Missing ServerStorage/" .. ROOT_NAME .. "/" .. ODM_FOLDER_NAME
    end
    return folder
end

local function inspectInstance(instance)
    local findings = {}
    local parts = {}
    for _, descendant in ipairs(instance:GetDescendants()) do
        if descendant:IsA("BasePart") then
            table.insert(parts, descendant)
            if descendant.Anchored then
                table.insert(findings, "Anchored part: " .. descendant:GetFullName())
            end
            if descendant.CanTouch or descendant.CanQuery then
                -- Not necessarily wrong; flag for deliberate collision/query review.
                table.insert(findings, "Review collision/query flags: " .. descendant:GetFullName())
            end
        elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
            table.insert(findings, "Unexpected executable script inside asset: " .. descendant:GetFullName())
        end
    end

    if #parts == 0 then
        table.insert(findings, "No BaseParts found")
    end

    local primary = instance:IsA("Model") and instance.PrimaryPart or nil
    if instance:IsA("Model") and not primary then
        table.insert(findings, "Model has no PrimaryPart (set one if this asset needs model pivoting)")
    end

    return #parts, findings
end

local folder, folderError = findODMFolder()
if not folder then
    warn("[AOT ODM AUDIT] " .. folderError)
    return
end

local totalParts = 0
local totalAssets = 0
for _, asset in ipairs(folder:GetChildren()) do
    totalAssets += 1
    local count, findings = inspectInstance(asset)
    totalParts += count
    print(string.format("[AOT ODM AUDIT] %s | BaseParts=%d", asset:GetFullName(), count))
    for _, finding in ipairs(findings) do
        warn("[AOT ODM AUDIT] " .. finding)
    end
end

print(string.format(
    "[AOT ODM AUDIT] Complete | Assets=%d | BaseParts=%d",
    totalAssets,
    totalParts
))
print("[AOT ODM AUDIT] Structural inspection only. Manually test R15 attachments, movement clearance, scale, and multiplayer replication.")
