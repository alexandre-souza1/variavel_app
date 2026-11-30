require "test_helper"

class AiModelSelectorTest < ActiveSupport::TestCase
  setup do
    AiSetting.current.update!(primary_model: "gemini-3.6-flash")
  end

  test "uses an administrator's individual preference" do
    admin = users(:one)
    admin.update!(role: :admin, preferred_ai_model: "gemini-4-hydrogen")

    assert_equal "gemini-4-hydrogen", AiModelSelector.for(admin)
  end

  test "uses a supervisor's individual preference" do
    supervisor = users(:two)
    supervisor.update!(role: :supervisor, preferred_ai_model: "gemini-3.8-flash")

    assert_equal "gemini-3.8-flash", AiModelSelector.for(supervisor)
  end

  test "uses the system default for regular users and unauthenticated collaborators" do
    regular_user = users(:two)
    regular_user.update!(role: :user)

    assert_equal "gemini-3.6-flash", AiModelSelector.for(regular_user)
    assert_equal "gemini-3.6-flash", AiModelSelector.for(nil)
  end
end
