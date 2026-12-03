class AddSlugToProvider < ActiveRecord::Migration[8.0]
  def change
    add_column :providers, :slug, :string
    add_index :providers, :slug, unique: true
  end
end
