class AddCreatorWorldToNodes < ActiveRecord::Migration[8.1]
  def change
    add_reference :nodes, :creator_world, foreign_key: true, index: true
  end
end
