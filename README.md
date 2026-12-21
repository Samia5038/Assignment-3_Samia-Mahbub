# EventHive Database

## Project Overview

EventHive is a PostgreSQL database for events and ticket bookings. It stores users, events and booking history. A booking saves the ticket price from the time it was made. Cancelling a booking returns its seats but keeps the booking row.

## Design Considerations

- The database has three tables: users, events and bookings.
- User roles and booking statuses use CHECK constraints.
- Event titles are not unique because different events can have the same title.
- A user can book the same event more than once.
- A booking stores its total price when tickets are booked. Later event price changes do not change that total.
- The booking function locks the event row before checking available seats.
- A new event starts with all its seats available. Supplied sample rows keep their given seat counts.
- Booking inserts do not adjust seats. This keeps the supplied sample seat counts unchanged.
- Cancelling a confirmed booking restores its seats. A cancelled booking cannot be confirmed again.
- Passwords are stored as hashes, not plain text.
- All tables have created_at and updated_at timestamps.

## Database Tables

### Users Table

Stores attendees and event organizers.

| Field | Type | Rules |
|---|---|---|
| id | BIGINT | Primary key, generated identity |
| name | TEXT | Required |
| email | TEXT | Required, unique |
| password | TEXT | Required, hashed |
| role | TEXT | Required, defaults to attendee; attendee or organizer |
| created_at | TIMESTAMPTZ | Required, defaults to now |
| updated_at | TIMESTAMPTZ | Required, defaults to now and refreshed on update |

### Events Table

Stores each event and its seat availability.

| Field | Type | Rules |
|---|---|---|
| id | BIGINT | Primary key, generated identity |
| title | TEXT | Required, not unique |
| description | TEXT | Required |
| category | TEXT | Required |
| date | TIMESTAMPTZ | Required |
| location | TEXT | Required |
| total_seats | INTEGER | Required, greater than zero |
| available_seats | INTEGER | Required, from zero to total_seats; starts equal to total_seats |
| price | NUMERIC(10,2) | Required, zero or more |
| organizer_id | BIGINT | Required, foreign key to users; delete restricted |
| created_at | TIMESTAMPTZ | Required, defaults to now |
| updated_at | TIMESTAMPTZ | Required, defaults to now and refreshed on update |

### Bookings Table

Stores ticket bookings and their status.

| Field | Type | Rules |
|---|---|---|
| id | BIGINT | Primary key, generated identity |
| event_id | BIGINT | Required, foreign key to events; delete restricted |
| attendee_id | BIGINT | Required, foreign key to users; delete restricted |
| tickets_booked | INTEGER | Required, at least one |
| total_price | NUMERIC(12,2) | Required, saved at booking time |
| status | TEXT | Required, defaults to confirmed; confirmed or cancelled |
| created_at | TIMESTAMPTZ | Required, defaults to now |
| updated_at | TIMESTAMPTZ | Required, defaults to now and refreshed on update |

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|:---:|:---:|---|
| User organizes events | 1:N | N:1 | A user can organize zero or more events. Each event has one organizer. |
| User makes bookings | 1:N | N:1 | A user can make zero or more bookings. Each booking has one attendee. |
| Event receives bookings | 1:N | N:1 | An event can have zero or more bookings. Each booking is for one event. |
| Users and events through bookings | M:N | M:N | A user can book many events, and an event can have many users. Bookings connect them. |

## ERD

ERD link: [EventHive ERD](https://drawsql.app/teams/samia-5/diagrams/eventhive-erd)

The diagram below shows the tables, fields, keys and relationship counts. Bookings connect users and events for attendance.

```mermaid
erDiagram
    USERS {
        BIGINT id PK "identity"
        TEXT name "required"
        TEXT email UK "required"
        TEXT password "hashed, required"
        TEXT role "required, default attendee; attendee or organizer"
        TIMESTAMPTZ created_at "required, default now"
        TIMESTAMPTZ updated_at "required, default now"
    }

    EVENTS {
        BIGINT id PK "identity"
        TEXT title "required, not unique"
        TEXT description "required"
        TEXT category "required"
        TIMESTAMPTZ date "required"
        TEXT location "required"
        INTEGER total_seats "required, greater than zero"
        INTEGER available_seats "required, default total_seats; zero to total_seats"
        NUMERIC price "NUMERIC(10,2), required, zero or more"
        BIGINT organizer_id FK "users.id, required"
        TIMESTAMPTZ created_at "required, default now"
        TIMESTAMPTZ updated_at "required, default now"
    }

    BOOKINGS {
        BIGINT id PK "identity"
        BIGINT event_id FK "events.id, required"
        BIGINT attendee_id FK "users.id, required"
        INTEGER tickets_booked "required, at least one"
        NUMERIC total_price "NUMERIC(12,2), required, zero or more, booking-time total"
        TEXT status "required, default confirmed; confirmed or cancelled"
        TIMESTAMPTZ created_at "required, default now"
        TIMESTAMPTZ updated_at "required, default now"
    }

    USERS ||--o{ EVENTS : "organizes / has organizer"
    USERS ||--o{ BOOKINGS : "makes / has attendee"
    EVENTS ||--o{ BOOKINGS : "receives / is for"
```

## queries.sql Explanation

### Query 1: INNER JOIN

This query shows every booking with the attendee name and event title. It includes cancelled bookings and sorts by booking ID.

### Query 2: NOT EXISTS

This query finds events with no booking rows. A cancelled booking still counts as booking history.

### Query 3: WHERE

This query finds tech events with available seats that start at or after the fixed Dhaka time. It sorts by event date and ID.

### Query 4: GROUP BY and HAVING

This query counts confirmed bookings and tickets and adds their saved totals for each event. HAVING keeps events with more than two confirmed bookings. Grouping by event ID keeps events with the same title separate.

## How to Run

Create an empty PostgreSQL database. Run these files in order:

1. `schema.sql`
2. `sample-data.sql` to load the test rows
3. `queries.sql` to run the four reports

For example, use `psql -d your_database -f schema.sql`, then run the other files with the same database name. `sample-data.sql` is for testing and is separate from the query file.

## Key Features

- Three tables with primary keys, foreign keys and CHECK constraints
- Seat checks when booking tickets and seat restoration when cancelling
- Booking totals keep the ticket price from the time of booking
- Four queries use joins, existence checks, filtering and grouping
- Sample data includes 5 users, 7 events and 15 bookings

## Viva Video

Viva video link: `<add your video link here>`

## Conclusion

EventHive uses users, events and bookings to track ticket sales and event attendance. The queries show booking history, events with no bookings, available tech events and confirmed sales by event.
