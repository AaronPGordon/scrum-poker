# Create a test room
Room.create!(
  name: "Test Planning Session",
  host_id: "test-host-id",
  current_ticket: {
    title: "Implement user authentication",
    jira_link: "https://jira.example.com/browse/PROJ-123"
  },
  estimates_revealed: false
)