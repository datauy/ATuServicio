class Indicator < ApplicationRecord
  belongs_to :section

  enum :itype, [
    "value",
    "boolean",
    "array",
    "percent"
  ]

  def self.ransackable_attributes(auth_object = nil)
    ["abbr", "created_at", "description", "id", "id_value", "is_active", "key", "section", "section_id", "title", "updated_at", "weight", "max_value", "itype"]
  end
  def self.ransackable_associations(auth_object = nil)
    ["section"]
  end
end
