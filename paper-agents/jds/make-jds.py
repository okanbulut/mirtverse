"""Build the JDS version (jds/paper-jds.tex, jds/refs-jds.bib) from paper.tex and refs.bib.

Run from paper-agents/: python3 jds/make-jds.py
"""
import os
import re

src = open("paper.tex").read()
body = src.split(r"\end{abstract}", 1)[1].split(r"\printbibliography", 1)[0]

# Citations: biblatex -> natbib
body = body.replace(r"\parencite[see also][]{", r"\citep[see also][]{")
body = body.replace(r"\textcite{", r"\citet{").replace(r"\parencite{", r"\citep{")

# End matter: JDS wants Supplementary Material and an AI Use Disclosure section
body = body.split(r"\section*{Software and Data Availability}")[0]
end = open("jds/endmatter.tex").read()
# The model name is passed at build time (AI_MODEL) rather than stored in the repository.
model = os.environ.get("AI_MODEL", "")
body += end.replace("@AIMODEL@", (", model " + model) if model else "")

head = open("jds/frontmatter.tex").read()
open("jds/paper-jds.tex", "w").write(head + body + "\n\\bibliographystyle{jds2}\n\\bibliography{refs-jds}\n\n\\end{document}\n")

# Bibliography: biblatex fields -> BibTeX fields
bib = open("refs.bib").read()
bib = re.sub(r"\bjournaltitle\s*=", "journal =", bib)
bib = re.sub(r"\blocation\s*=", "address =", bib)
bib = bib.replace("@collection{", "@book{")
def arxiv(m):
    e = m.group(0)
    ep = re.search(r"eprint\s*=\s*\{([^}]*)\}", e)
    if ep and e.startswith("@misc") and "howpublished" not in e:
        e = e.replace("eprinttype", "howpublished = {arXiv preprint arXiv:%s},\n  eprinttype" % ep.group(1), 1)
    if re.match(r"@(misc|manual)", e) and "howpublished" not in e:
        u = re.search(r"\burl\s*=\s*\{([^}]*)\}", e)
        d = re.search(r"\bdoi\s*=\s*\{([^}]*)\}", e)
        link = u.group(1) if u else ("https://doi.org/" + d.group(1) if d else None)
        if link:
            e = re.sub(r"(title\s*=\s*\{.*?\},\n)", lambda m: m.group(1) + "  howpublished = {\\url{%s}},\n" % link, e, count=1, flags=re.S)
    return e
bib = re.sub(r"@\w+\{[^@]*", arxiv, bib)
bib = bib.replace("howpublished = {\\url{https://doi.org/10.31234", "howpublished = {PsyArXiv preprint, \\url{https://doi.org/10.31234")
open("jds/refs-jds.bib", "w").write(bib)
