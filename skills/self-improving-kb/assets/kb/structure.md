<!-- Covers KB layout and navigation rules; load before adding, moving, or indexing KB docs. -->
# Structure

- Every content directory at every depth has an `index.md`. Hidden tool and configuration directories are excluded.
- An `index.md` holds one line on the directory's scope, then its immediate children with a one-line summary each. Nothing else.
- Do not copy a child doc's content into an index.
- Navigation goes from the root `index.md` to a child `index.md` to a topic doc.
- Create a subdirectory only when a topic has three or more docs. Otherwise keep docs flat.
- The first line of a topic doc is an HTML comment: what the doc covers and when to load it.
- Keep docs dense and factual. One topic per doc.
- Treat docs you have not opened as unknown. Do not infer their contents from filenames.
