class AddTypeToIndicator < ActiveRecord::Migration[8.0]
  def change
    add_column :indicators, :itype, :integer
  end
end
