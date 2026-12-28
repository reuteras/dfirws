# dfirws artifact knowledge base

Offline notes on forensic artifacts: where they are, how to read them, what they prove and what they do not. `enrichment.ps1` copies this folder to `enrichment\knowledge`, which the sandbox maps to `C:\enrichment\knowledge`.

The knowledge base covers artifacts that the larger offline collections (see below) do not describe yet, or describe without the interpretation an examiner needs. Each artifact is one YAML file under a folder per operating system.

## Entry format

The top-level `name`, `doc`, `sources`, `supported_os` and `urls` keys follow the [ForensicArtifacts definition format](https://artifacts.readthedocs.io/en/latest/sources/Format-specification.html), so the `sources` block can be sent upstream as is. Everything dfirws adds sits under `knowledge`.

```yaml
name: WindowsExampleArtifact          # ForensicArtifacts style CamelCase name
doc: One-line description.
sources:                              # ForensicArtifacts sources (FILE, REGISTRY_KEY, REGISTRY_VALUE, ...)
- type: FILE
  attributes:
    paths: ['%%environ_systemroot%%\path\to\file']
    separator: '\'
supported_os: [Windows]
urls: ['https://...']
knowledge:
  title: Human readable title
  aliases: []                         # other names, binaries or services
  first_seen: Windows build or version where it was first observed
  last_reviewed: YYYY-MM-DD
  confidence: low | medium | high     # how well tested the description is
  report:                             # shown by "dfirws - Investigate", see below
    summary: One sentence
    shows: []
    does_not_prove: []
    watch_out: []
  analysis_value: []                  # short statements of what the artifact can show
  mitre_attack: []                    # ATT&CK technique IDs it helps with
  files: []                           # path, format, contents, lifetime
  registry: []                        # key, values, meaning
  format: {}                          # schema, encodings, timestamp formats
  interpretation: []                  # how to read fields correctly
  caveats: []                         # what it does not prove, gaps, pitfalls
  collection: []                      # commands or tool steps to acquire it
  parsing: []                         # dfirws tools and example queries
  correlate_with: []                  # other artifacts to pair with
  references: []                      # id, title, url, author, date
```

`dfirws - Investigate` shows the `report` block, and reads it without a YAML parser. Write each value there on one line, without quotes, and without a colon or `#` followed or preceded by a space. Connect the entry to a file type with `Notes` in `setup\utils\evidence-type.ps1`.

End each entry in `interpretation` and `caveats` with the `id` of its sources, for example `[ms-usn]`. Use `[test]` for something that was tested for the entry, with the build in `confidence_note`, and `[unconfirmed]` for a claim without a source. `aidd.yaml` is older and has no markers.

Keep facts tied to a reference, and record the build the observations came from. Write down what is unknown as well as what is known.

## Search

```powershell
rg -i "loaded dll" C:\enrichment\knowledge C:\enrichment\git\artifacts-kb C:\enrichment\git\windows-forensic-artifacts C:\enrichment\git\wiki\docs
```

## Other offline collections in enrichment\git

| Folder | Project | Content |
|--------|---------|---------|
| `artifacts` | [ForensicArtifacts](https://github.com/ForensicArtifacts/artifacts) | Machine-readable YAML definitions of artifact paths and registry keys (`artifacts\data`) |
| `artifacts-kb` | [Artifacts KB](https://github.com/ForensicArtifacts/artifacts-kb) | Short Markdown descriptions per artifact (`docs\sources`) |
| `windows-forensic-artifacts` | [Psmths/windows-forensic-artifacts](https://github.com/Psmths/windows-forensic-artifacts) | One Markdown page per Windows artifact with location, interpretation, examples and caveats |
| `wiki` | [Forensics Wiki](https://forensics.wiki/) | Artifact, file format and tool pages as Markdown (`docs`) |
| `dtformats` | [libyal/dtformats](https://github.com/libyal/dtformats) | File format specifications (`documentation`) |
