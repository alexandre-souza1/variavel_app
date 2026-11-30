class AiModelSelector
  def self.for(user)
    preferred = user.preferred_ai_model if user&.can_choose_ai_model_preference?
    preferred.presence || AiSetting.current.primary_model
  end
end
