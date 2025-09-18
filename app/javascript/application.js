// Entry point for the build script in your package.json
import "@hotwired/turbo-rails"
import "./controllers"
import "./channels"

// Store session ID in window for easy access
window.sessionId = document.querySelector('meta[name="session-id"]')?.content