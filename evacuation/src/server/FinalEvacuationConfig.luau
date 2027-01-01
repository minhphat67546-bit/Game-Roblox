-- Supply all three numeric IDs for two places in ONE approved experience.
-- Never put a reserved server, ticket, credential or user ID in this file.
return table.freeze({
    approved=false, gameId=0, lobbyPlaceId=0, raidPlaceId=0,
    maxAttempts=3, admissionSeconds=120, returnSeconds=120,
})
