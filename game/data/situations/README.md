# Situations

Own each situation's posts and workstation records, the Resource classes that describe them, and `SituationLoader`, which checks everything before a match starts. Only the host loads a situation. Phones get only what `to_safe_post()` and `to_public_dict()` return.

## Where records go

Each record is its own `.tres` file, in a folder named after the situation file:

```text
resources/virus/
├── lunaria_outbreak.tres
└── lunaria_outbreak/
    ├── records/barangay_hall/*.tres                 Genuine records
    └── planted_fake_records/barangay_hall/*.tres    Fake records the Peddler can plant
```

The loader finds these files by itself, so never list them in the situation file. A missing folder means no records.

## Adding a workstation's records

1. Extend `WorkstationRecordResource` with the fields that workstation shows.
2. Override `find_problem()` to check those fields, and `to_public_dict()` to add them to what phones receive.
3. In the editor, create record files of that class in the folders above.

## Ids

- **Records:** `<workstation_id>_<three digits>`, such as `barangay_hall_007`. Number genuine and fake records together, in mixed order, because phones receive the id.
- **Posts:** `post_<three digits>`, unique across `posts` and `peddler_fakes`. The posts use shuffled numbers from 001 to 200 with gaps. Give a post in `peddler_fakes` one of the unused numbers in that range, so its id doesn't show that the Peddler uploaded it.
- **Links:** `related_post_ids` takes ids from the same situation. The same number is a different post in another situation.
