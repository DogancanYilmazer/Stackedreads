# API sources

## Google Books

Used for primary metadata search.

Examples:

```text
GET https://www.googleapis.com/books/v1/volumes?q=intitle:dune
GET https://www.googleapis.com/books/v1/volumes?q=inauthor:asimov
GET https://www.googleapis.com/books/v1/volumes?q=isbn:9780441172719
GET https://www.googleapis.com/books/v1/volumes?q=subject:fiction&orderBy=newest&showPreorders=true
```

## Open Library

Used as fallback for ISBN and general search.

```text
GET https://openlibrary.org/search.json?isbn=9780441172719
GET https://openlibrary.org/search.json?q=dune
```

## Gutendex

Used for legal public-domain downloadable books.

```text
GET https://gutendex.com/books?search=pride+austen&mime_type=application/epub+zip
```

## NYT Books

Optional Top Books source when `NYT_BOOKS_API_KEY` is set in `.env`.
