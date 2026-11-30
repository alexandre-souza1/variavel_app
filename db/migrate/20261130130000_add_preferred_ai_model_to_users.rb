class AddPreferredAiModelToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :preferred_ai_model, :string
  end
end
