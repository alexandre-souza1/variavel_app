require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "exposes the financial sector label" do
    assert_equal ["frota"], User.new(sector: :fleet).budget_sectors
    assert_equal ["rota", "as"], User.new(sector: :du).budget_sectors
    assert_equal "rota", User.new(sector: :du).budget_sector
    assert_equal "armazem", User.new(sector: :warehouse).budget_sector
    assert_equal "financeiro", User.new(sector: :finance).budget_sector
  end

  test "clears personal AI model preferences when the role cannot choose one" do
    user = users(:two)
    user.update!(role: :supervisor, preferred_ai_model: "gemini-4-hydrogen")
    assert_equal "gemini-4-hydrogen", user.preferred_ai_model

    user.update!(role: :user)
    assert_nil user.preferred_ai_model
  end

  test "rejects preferred AI models outside the configured catalog" do
    user = users(:one)
    user.update!(role: :admin)
    user.preferred_ai_model = "unknown-model"

    assert_not user.valid?
    assert user.errors[:preferred_ai_model].any?
  end
end
