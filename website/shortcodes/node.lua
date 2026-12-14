-- {{< node "Theorem 4.5" [text="..."] [badge=false] >}}: link to a blueprint node, with its Lean badge.
-- `zs-nodes` and `zs-blueprint` (anon profile) select another index and page.
-- {{< supp "A.5" >}} shows the supplement's number (anon profile, `zs-supp: true`).

local index = nil

local function meta_str(meta, key, default)
  local v = meta and meta[key]
  if v == nil then return default end
  return pandoc.utils.stringify(v)
end

local function load_index(meta)
  if index then return index end
  local name = meta_str(meta, "zs-nodes", "_nodes.json")
  local f = nil
  for _, dir in ipairs({ quarto.project.directory or ".", ".", quarto.project.offset or "." }) do
    f = f or io.open(dir .. "/" .. name, "r")
  end
  if not f then error("node shortcode: " .. name .. " not found; run gen_blueprint.py or gen_review_proofs.py") end
  index = quarto.json.decode(f:read("a"))
  f:close()
  return index
end

local function blueprint_href(meta, anchor)
  local offset = quarto.project.offset or "."
  return offset .. "/" .. meta_str(meta, "zs-blueprint", "proofs.html") .. "#" .. anchor
end

return {
  ["node"] = function(args, kwargs, meta)
    local label = pandoc.utils.stringify(args[1])
    local entry = load_index(meta)[label]
    if not entry and meta and meta["zs-nodes"] then
      -- may sit in a hidden block; review-numbers.lua fails if it survives
      return pandoc.Span(label, pandoc.Attr("", { "zs-missing-node" }))
    end
    if not entry then
      error("node shortcode: no blueprint node '" .. label .. "' (use the labels of revision 3 of " ..
        "the theory note; doc/theory/revision-3-map.md, Table C, maps the old ones)")
    end
    local text = pandoc.utils.stringify(kwargs["text"] or "")
    -- a no-break space, so review-numbers.lua does not renumber it again
    if text == "" then text = entry.text and entry.text:gsub(" ", "\u{a0}", 1) or label end
    local where = entry.text and (entry.where or "") or ("Theory note, " .. (entry.where or ""))
    local link = pandoc.Link(text, blueprint_href(meta, entry.anchor), where)
    if pandoc.utils.stringify(kwargs["badge"] or "") == "false" then
      return link
    end
    local badge = pandoc.Span(entry.lean, pandoc.Attr("", { "badge", entry.class }))
    return pandoc.Inlines({ link, pandoc.Space(), badge })
  end,
  -- {{< supp "A.5" >}}: the supplement's number of a result, shown only where `zs-supp` is set.
  ["supp"] = function(args, kwargs, meta)
    if meta_str(meta, "zs-supp", "false") ~= "true" then return pandoc.Inlines({}) end
    return pandoc.Span("Supplement " .. pandoc.utils.stringify(args[1]), pandoc.Attr("", { "supp-tag" }))
  end,
}
