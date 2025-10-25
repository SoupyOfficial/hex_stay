package com.jsc.hex_stay.web.dto;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public record CalendarDay(
        LocalDate date,
        List<AvailabilityByRoomType> availabilityByRoomType
) {
    public record AvailabilityByRoomType(UUID roomTypeId, int available, Double minPrice) {}
}
