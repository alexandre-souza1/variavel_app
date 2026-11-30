require "test_helper"

class Admin::UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two)
  end

  test "should get index" do
    get admin_users_index_url
    assert_response :success
  end

  test "should get edit" do
    get edit_admin_user_url(@user)
    assert_response :success
  end

  test "should get update" do
    patch admin_user_url(@user), params: { user: { email: @user.email } }
    assert_response :success
  end

  test "admin can set their own preferred model from their profile" do
    admin = users(:one)
    get admin_users_index_url, params: { edit_user_id: admin.id }
    assert_response :success
    assert_select "select#user_preferred_ai_model"

    patch admin_user_url(admin), params: { user: { preferred_ai_model: "gemini-4-hydrogen" } }
    assert_response :success
    assert_equal "gemini-4-hydrogen", admin.reload.preferred_ai_model
  end

  test "supervisor can set their own preferred model from their profile" do
    supervisor = users(:two)
    supervisor.update!(role: :supervisor)
    sign_in supervisor

    get admin_users_index_url
    assert_response :success
    assert_select "select#user_preferred_ai_model"

    patch admin_user_url(supervisor), params: { user: { preferred_ai_model: "gemini-3.8-flash" } }
    assert_response :success
    assert_equal "gemini-3.8-flash", supervisor.reload.preferred_ai_model
  end

  test "regular user cannot see or change a preferred model" do
    regular_user = users(:two)
    sign_in regular_user

    get admin_users_index_url
    assert_response :success
    assert_select "select#user_preferred_ai_model", count: 0

    patch admin_user_url(regular_user), params: { user: { preferred_ai_model: "gemini-4-hydrogen" } }
    assert_response :success
    assert_nil regular_user.reload.preferred_ai_model
  end

  test "admin cannot change another user's personal model preference" do
    patch admin_user_url(@user), params: { user: { preferred_ai_model: "gemini-4-hydrogen" } }
    assert_response :success
    assert_nil @user.reload.preferred_ai_model
  end
end
