-- With `zs-nodes` set (anon profile): "Theorem 8.11" and links to proofs.qmd#node-... are
-- renumbered to the proofs document. A result it lacks stops the render. Runs post-quarto, so
-- blocks the profile hides are already gone.

local KINDS = { Theorem = true, Lemma = true, Proposition = true, Corollary = true, Example = true,
  Definition = true }

local index, page, enabled = nil, nil, false
local missing = {}

local function str(v) return v and pandoc.utils.stringify(v) or nil end

local function lookup(label, where)
  local e = index[label]
  if not e then
    missing[#missing + 1] = label .. " (" .. where .. ")"
    return nil
  end
  return e
end

-- "Theorem" Space "8.11)," -> "Theorem" Space "9.11),"
local function inlines(els)
  if not enabled then return nil end
  local changed = false
  for i = 1, #els - 2 do
    local a, s, b = els[i], els[i + 1], els[i + 2]
    local lead, word = "", nil
    if a.t == "Str" then lead, word = a.text:match("^(%p*)(%a+)$") end
    if word and KINDS[word] and s.t == "Space" and b.t == "Str" then
      local num, rest = b.text:match("^(%d+%.%d+)(.*)$")
      if num and not rest:match("^%.%d") then
        local e = lookup(word .. " " .. num, "text")
        if e then
          local kind, newnum = e.text:match("^(%a+) (.+)$")
          els[i] = pandoc.Str(lead .. kind)
          els[i + 2] = pandoc.Str(newnum .. rest)
          changed = true
        end
      end
    end
  end
  if changed then return els end
end

local function link(el)
  if not enabled then return nil end
  local kind, a, b = el.target:match("proofs%.[qh][mt][dm]l?#node%-(%a+)%-(%d+)%-(%d+)$")
  if not kind then
    if el.target:match("^[%./]*proofs%.qmd$") or el.target:match("^[%./]*proofs%.html$") then
      el.target = el.target:gsub("proofs%.[qh][mt][dm]l?$", page)
      return el
    end
    return nil
  end
  local label = kind:sub(1, 1):upper() .. kind:sub(2) .. " " .. a .. "." .. b
  local e = lookup(label, "link")
  if not e then return nil end
  local offset = quarto.project.offset or "."
  el.target = offset .. "/" .. page .. "#" .. e.anchor
  if pandoc.utils.stringify(el.content):match("^§") then
    el.content = { pandoc.Str(e.text:match("^%a+") .. "\u{a0}" .. e.text:match(" (.+)$")) }
  end
  return el
end

return {
  {
    Meta = function(meta)
      local nodes = str(meta["zs-nodes"])
      local off = meta["zs-renumber"]
      if not nodes or off == false or str(off) == "false" then return nil end
      local f = nil
      for _, dir in ipairs({ quarto.project.directory or ".", ".", quarto.project.offset or "." }) do
        f = f or io.open(dir .. "/" .. nodes, "r")
      end
      if not f then error("review-numbers: " .. nodes .. " not found; run gen_review_proofs.py") end
      index = quarto.json.decode(f:read("a"))
      f:close()
      page = str(meta["zs-blueprint"]) or "proofs.html"
      enabled = true
    end,
  },
  {
    Span = function(el)
      if enabled and el.classes:includes("zs-missing-node") then
        lookup(pandoc.utils.stringify(el), "node")
      end
    end,
    Inlines = inlines,
    Link = link,
    Pandoc = function(doc)
      if #missing > 0 then
        error("review-numbers: " .. (quarto.doc.input_file or "?") .. " cites results the proofs " ..
          "document leaves out: " .. table.concat(missing, ", "))
      end
    end,
  },
}
