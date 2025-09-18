require "test_helper"

class HealthControllerTest < ActionDispatch::IntegrationTest
  test "should get health check status" do
    get healthcheck_url
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert_equal "ok", json_response["status"]
    assert_includes json_response.keys, "timestamp"
    assert_includes json_response.keys, "database"
    assert_includes json_response.keys, "redis"
    assert_equal Rails.env, json_response["environment"]
  end

  test "should not require authentication" do
    get healthcheck_url
    assert_response :success
  end
end
