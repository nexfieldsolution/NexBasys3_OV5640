# Create a new Vivado project for Basys 3 OV5640 (customized)
create_project -force ov5640_basys3 ./ov5640_basys3 -part xc7a35tcpg236-1

# Add source files
add_files [glob ./src/*.v]
add_files [glob ./src/i2c_master/*.v]

# Add constraints
add_files -fileset constrs_1 ./constraints/ov5640_basys3.xdc

# Set top module
set_property top top_level [current_fileset]

update_compile_order -fileset sources_1

puts "INFO: Vivado project ov5640_basys3 created successfully."
