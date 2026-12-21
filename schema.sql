CREATE TABLE users (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    password TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'attendee'
        CHECK (role IN ('attendee', 'organizer')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE events (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    category TEXT NOT NULL,
    date TIMESTAMPTZ NOT NULL,
    location TEXT NOT NULL,
    total_seats INTEGER NOT NULL CHECK (total_seats > 0),
    available_seats INTEGER NOT NULL,
    price NUMERIC(10, 2) NOT NULL CHECK (price >= 0),
    organizer_id BIGINT NOT NULL
        REFERENCES users (id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (available_seats >= 0 AND available_seats <= total_seats)
);

CREATE TABLE bookings (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    event_id BIGINT NOT NULL
        REFERENCES events (id) ON DELETE RESTRICT,
    attendee_id BIGINT NOT NULL
        REFERENCES users (id) ON DELETE RESTRICT,
    tickets_booked INTEGER NOT NULL CHECK (tickets_booked >= 1),
    total_price NUMERIC(12, 2) NOT NULL CHECK (total_price >= 0),
    status TEXT NOT NULL DEFAULT 'confirmed'
        CHECK (status IN ('confirmed', 'cancelled')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX events_organizer_id_idx ON events (organizer_id);
CREATE INDEX bookings_event_id_idx ON bookings (event_id);
CREATE INDEX bookings_attendee_id_idx ON bookings (attendee_id);

CREATE FUNCTION set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := NOW();
    RETURN NEW;
END;
$$;

CREATE TRIGGER users_set_updated_at
BEFORE UPDATE ON users
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER events_set_updated_at
BEFORE UPDATE ON events
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

CREATE FUNCTION initialize_event_seats()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.available_seats IS NULL THEN
        NEW.available_seats := NEW.total_seats;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER events_initialize_seats
BEFORE INSERT ON events
FOR EACH ROW
EXECUTE FUNCTION initialize_event_seats();

CREATE TRIGGER bookings_set_updated_at
BEFORE UPDATE ON bookings
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

CREATE FUNCTION check_booking_attendee()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    event_organizer_id BIGINT;
BEGIN
    SELECT e.organizer_id
    INTO event_organizer_id
    FROM events AS e
    WHERE e.id = NEW.event_id;

    IF event_organizer_id = NEW.attendee_id THEN
        RAISE EXCEPTION 'An organizer cannot book their own event';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER bookings_check_attendee
BEFORE INSERT ON bookings
FOR EACH ROW
EXECUTE FUNCTION check_booking_attendee();

CREATE FUNCTION protect_booking_history()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.event_id IS DISTINCT FROM OLD.event_id
       OR NEW.attendee_id IS DISTINCT FROM OLD.attendee_id
       OR NEW.tickets_booked IS DISTINCT FROM OLD.tickets_booked
       OR NEW.total_price IS DISTINCT FROM OLD.total_price THEN
        RAISE EXCEPTION 'Booking details cannot be changed';
    END IF;

    IF OLD.status = 'cancelled' AND NEW.status = 'confirmed' THEN
        RAISE EXCEPTION 'A cancelled booking cannot be confirmed again';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER bookings_protect_history
BEFORE UPDATE ON bookings
FOR EACH ROW
EXECUTE FUNCTION protect_booking_history();

CREATE FUNCTION restore_cancelled_booking_seats()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.status = 'confirmed' AND NEW.status = 'cancelled' THEN
        UPDATE events
        SET available_seats = available_seats + OLD.tickets_booked
        WHERE id = OLD.event_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER bookings_restore_cancelled_seats
AFTER UPDATE ON bookings
FOR EACH ROW
EXECUTE FUNCTION restore_cancelled_booking_seats();

CREATE FUNCTION book_tickets(
    p_event_id BIGINT,
    p_attendee_id BIGINT,
    p_qty INTEGER
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    event_organizer_id BIGINT;
    event_price NUMERIC(10, 2);
    seats_available INTEGER;
    new_booking_id BIGINT;
BEGIN
    IF p_qty IS NULL OR p_qty < 1 THEN
        RAISE EXCEPTION 'Ticket quantity must be at least one';
    END IF;

    SELECT e.organizer_id, e.price, e.available_seats
    INTO event_organizer_id, event_price, seats_available
    FROM events AS e
    WHERE e.id = p_event_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Event % does not exist', p_event_id;
    END IF;

    IF event_organizer_id = p_attendee_id THEN
        RAISE EXCEPTION 'An organizer cannot book their own event';
    END IF;

    IF seats_available < p_qty THEN
        RAISE EXCEPTION 'Not enough seats available';
    END IF;

    UPDATE events
    SET available_seats = available_seats - p_qty
    WHERE id = p_event_id;

    INSERT INTO bookings (
        event_id,
        attendee_id,
        tickets_booked,
        total_price
    )
    VALUES (
        p_event_id,
        p_attendee_id,
        p_qty,
        event_price * p_qty
    )
    RETURNING id INTO new_booking_id;

    RETURN new_booking_id;
END;
$$;
