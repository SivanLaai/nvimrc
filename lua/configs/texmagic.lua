-- This module only describes builds. Texlab initializes TeXMagic for each client.
local function engine(flag)
  return {
    executable = "latexmk",
    args = {
      flag,
      "-interaction=nonstopmode",
      "-synctex=1",
      "--output-directory=build",
      "-bibfudge-",
      "%f",
    },
    pdfDirectory = "build",
    auxDirectory = "build",
    logDirectory = "build",
    -- VimTeX already watches the project. Only build here on :LspTexlabBuild.
    onSave = false,
    forwardSearchAfter = true,
  }
end

return {
  engines = {
    pdflatex = engine("-pdf"),
    lualatex = engine("-pdflua"),
    xelatex = engine("-xelatex"),
  },
}
