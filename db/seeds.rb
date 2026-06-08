# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end
Node.destroy_all

world = Node.create!(title: "Mondo", content_type: "world")

north = world.children.create!(title: "Mare del Nord", content_type: "sea")
center = world.children.create!(title: "Mare del Centro", content_type: "sea")
south = world.children.create!(title: "Mare del Sud", content_type: "sea")

chart = center.children.create!(title: "Carta Nautica PosturaCorretta", content_type: "nautical_chart")
island = chart.children.create!(title: "Isola PosturaCorretta", content_type: "island")

part = island.children.create!(title: "Postura e Fisiologia", content_type: "island_part")
metro = part.children.create!(title: "Mappa Metro Igiene Posturale", content_type: "metro_map")
line = metro.children.create!(title: "Linea Mobilità Articolare", content_type: "metro_line")
line.children.create!(title: "Stazione 01 - Valutazione", content_type: "metro_station")
line.children.create!(title: "Stazione 02 - Mobilità", content_type: "metro_station")