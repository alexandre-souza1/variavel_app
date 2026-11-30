class AddGemini38FlashAndHydrogenLimits < ActiveRecord::Migration[7.1]
  def up
    limits = {
      "gemini-3.8-flash" => { rpm: 5, tpm: 250_000, rpd: 20 },
      "gemini-4-hydrogen" => { rpm: 5, tpm: 250_000, rpd: 20 }
    }
    execute <<~SQL
      UPDATE ai_settings
      SET model_limits = model_limits || '#{limits.to_json}'::jsonb
    SQL
  end

  def down
    execute <<~SQL
      UPDATE ai_settings
      SET model_limits = model_limits - 'gemini-3.8-flash' - 'gemini-4-hydrogen'
    SQL
  end
end
