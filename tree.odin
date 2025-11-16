package main

import "core:fmt"
import "core:math"
import "core:math/rand"

BOX_HEIGHT          :: 3
MAX_TOP_WIDTH       :: 35
MOUND_THRESHOLD     :: 0.1
SOIL_CHAR_THRESHOLD :: 0.1
MOUND_WIDTH_MEAN    :: 2.0
MOUND_WIDTH_STD_DEV :: 1.0

SOIL_CHARS :: ".~*"

SOIL_COLOUR   :: RGB{ 0, 150, 0 }
BOX_COLOUR    :: RGB{ 200, 200, 200 }
BRANCH_COLOUR :: ColourRange{ 200, 255, 150, 255, 0, 0 }

ANGLE_STD_DEV     :: 8.0 * math.PI / 180.0
LEN_SCALE         :: 0.75
MAX_INITIAL_WIDTH :: 6

draw_box :: proc ( win    : ^Window,
                   root_x : int,
                   root_y : int ) {
    
    box_top_width := min( win.width / 3, MAX_TOP_WIDTH )
    if box_top_width % 2 == 0 {
        
        box_top_width += 1
    }
    
    root_inx1, root_inx2 := plane_to_screen( win, f64( root_x ), f64( root_y ) )
    
    soil_chars := SOIL_CHARS
    
    for i in 0 ..< BOX_HEIGHT {
        inx1  := root_inx1 + i
        width := box_top_width - i * 2
        
        for x in 0 ..< width {
            inx2 := root_inx2 - width / 2 + x
            
            char   : string
            colour : RGB
            
            if x == 0 {
                
                char   = "\\"
                colour = BOX_COLOUR
            } else if x == width - 1 {
                
                char   = "/"
                colour = BOX_COLOUR
            } else if i == 0 {
                
                char   = "_"
                colour = SOIL_COLOUR
            } else if i == BOX_HEIGHT - 1 {
                
                char   = "_"
                colour = BOX_COLOUR
            } else {
                
                if rand.float64( ) < SOIL_CHAR_THRESHOLD {
                   
                    char = string( [ ]u8{ soil_chars[ rand.int_max( len( soil_chars ) ) ] } )
                } else {
                    
                    char = " "
                }
                colour = SOIL_COLOUR
            }
            
            set_char_instant( win, f64( inx1 ), f64( inx2 ), char, colour, true )
        }
    }
    
    draw_box_feet( win, root_inx1, root_inx2, box_top_width )
    draw_all_mounds( win, root_inx1, root_inx2, box_top_width )
}

draw_box_feet :: proc ( win           : ^Window,
                        root_inx1     : int,
                        root_inx2     : int,
                        box_top_width : int ) {
    
    inx1   := root_inx1 + BOX_HEIGHT
    offset := box_top_width / 2 - BOX_HEIGHT - 1
    
    signs := [ 2 ]int{ -1, 1 }
    for sign in signs {
        
        inx2 := root_inx2 + sign * offset
        set_char_instant( win, f64( inx1 ), f64( inx2 ), "‾", BOX_COLOUR, true )
    }
}

draw_all_mounds :: proc ( win           : ^Window,
                          root_inx1     : int,
                          root_inx2     : int,
                          box_top_width : int ) {
    num_drawn := 0
    for i in 1 ..< box_top_width {
        
        inx2 := root_inx2 - box_top_width / 2 + i
        
        if rand.float64( ) < MOUND_THRESHOLD / f64( num_drawn + 1 ) {
            
            num_drawn += 1
            max_width := box_top_width - i - 1
            draw_mound( win, root_inx1, inx2, max_width )
        }
    }
}

draw_mound :: proc ( win        : ^Window,
                     inx1       : int,
                     start_inx2 : int,
                     max_width  : int ) {
    
    top_width := int( rand.float64( ) * MOUND_WIDTH_STD_DEV * 2 + MOUND_WIDTH_MEAN )
    top_width = min( top_width, max_width - 2 )
    
    if top_width <= 0 {
        
        return
    }
    
    for i in 0 ..< top_width + 2 {
        
        inx2 := start_inx2 + i
        char := "-"
        if i == 0 || i == top_width + 1 {
            
            char = "."
        }
        set_char_instant( win, f64( inx1 ), f64( inx2 ), char, SOIL_COLOUR, true )
    }
}

draw_tree_base :: proc ( win         : ^Window,
                         root_x      : int,
                         trunk_width : int ) {
                            
    // inx1, inx2 := plane_to_screen( win, f64( root_x ), f64( BOX_HEIGHT + 4 ) )
    inx1, inx2 := plane_to_screen( win, f64( root_x ), f64( BOX_HEIGHT + 5 ) )
    
    left_x := inx2 - trunk_width / 2
    right_x := inx2 + trunk_width / 2
    
    if trunk_width % 2 == 0 {
        
        right_x -= 1
    }
    
    yellow := RGB{ 255, 255, 0 }
    set_char_instant( win, f64( inx1 ), f64( left_x - 2 ), ".",   yellow, true )
    set_char_instant( win, f64( inx1 ), f64( left_x - 1 ), "/",   yellow, true )
    set_char_instant( win, f64( inx1 ), f64( right_x + 1 ), "\\", yellow, true )
    set_char_instant( win, f64( inx1 ), f64( right_x + 2 ), ".",  yellow, true )
}

get_end_coords :: proc ( start_x : f64,
                         start_y : f64,
                         length  : f64,
                         theta   : f64 ) -> 
                       ( f64,
                         f64 ) {
    
    x := start_x + length * math.sin( theta )
    y := start_y + length * math.cos( theta )
    return x, y
}

draw_leaves :: proc( win      : ^Window,
                     branch_x : f64,
                     branch_y : f64,
                     opts     : Options ) {
    
    NUM_LEAVES :: 4
    
    leaf_chars := opts.leaf_chars
    
    for _ in 0 ..< NUM_LEAVES {
        
        vel_x := rand.float64( ) * 2 - 1
        vel_y := rand.float64( ) * 2 - 1
        
        mag := math.sqrt( vel_x * vel_x + vel_y * vel_y )
        vel_x /= mag
        vel_y /= mag
        
        pos_x := branch_x
        pos_y := branch_y
        
        for i in 0 ..< opts.leaf_len {
            pos_x += vel_x
            pos_y += vel_y
            
            colour := RGB{ 0, rand.int_max( 180 ) + 75, 0 }
            char := string( [ ]u8{ leaf_chars[ rand.int_max( len( leaf_chars ) ) ] } )
            
            if opts.instant {
                
                set_char_instant( win, pos_x, pos_y, char, colour, false )
            } else {
                
                set_char_wait( win, pos_x, pos_y, char, colour, false, opts.wait_time )
            }
            
            weight := f64( i ) / f64( opts.leaf_len )
            vel_y -= weight
        }
    }
}

// Classic Tree
MEAN_BRANCHES    :: 2.0
BRANCHES_STD_DEV :: 0.5

draw_classic_tree :: proc ( win    : ^Window,
                            root_x : int,
                            root_y : int,
                            opts   : Options ) {
                               
    initial_width := int( opts.initial_len ) / 5
    initial_width = clamp( initial_width, 0, MAX_INITIAL_WIDTH )
    initial_angle := rand.float64( ) * ANGLE_STD_DEV * 2 - ANGLE_STD_DEV
    
    draw_box( win, root_x, root_y )
    draw_tree_base( win, root_x, initial_width )
    
    draw_classic_branch( win, f64( root_x ), f64( root_y ), 1, opts.initial_len, f64( initial_width ), initial_angle, opts )
}

draw_classic_branch :: proc ( win    : ^Window,
                              x      : f64,
                              y      : f64,
                              layer  : int,
                              length : f64,
                              width  : f64,
                              theta  : f64,
                              opts   : Options ) {
                                 
    if layer >= opts.num_layers {
        
        draw_leaves( win, x, y, opts )
        return
    }
    
    end_x, end_y := get_end_coords( x, y, length, theta )
    draw_line(win, x, y, end_x, end_y, BRANCH_COLOUR, int( math.round( width ) ) )
    
    sign := 1
    num_branches := max(0, int( rand.float64( ) * BRANCHES_STD_DEV * 2 + MEAN_BRANCHES ) )
    step := length / f64( num_branches ) if num_branches != 0 else 0
    new_width := max( 1, width - 1 )
    new_length := length * LEN_SCALE
    
    for i in 0 ..< num_branches {
        
        dist_up_branch := f64( i + 1 ) * step
        new_theta := theta + f64( sign ) * ( rand.float64( ) * ANGLE_STD_DEV * 2 - ANGLE_STD_DEV + opts.angle_mean )
        
        branch_x, branch_y := get_end_coords( x, y, dist_up_branch, theta )
        draw_classic_branch( win, branch_x, branch_y, layer + 1, new_length, new_width, new_theta, opts )
        
        sign *= -1
    }
}

// Fibonacci Tree
draw_fibonacci_tree :: proc ( win    : ^Window,
                             root_x : int,
                             root_y : int,
                             opts   : Options ) {
                                 
    fib := make( [ dynamic ]int )
    defer delete( fib )
    
    append( & fib, 1, 1 )
    for _ in 0 ..< opts.num_layers {
        
        append( & fib, fib[ len( fib ) - 1 ] + fib[ len( fib ) - 2 ] )
    }
    
    branch_nums := make( [ dynamic ][ dynamic ]int )
    defer {
        
        for bn in branch_nums {
            
            delete( bn )
        }
        delete( branch_nums )
    }
    
    first_layer := make( [ dynamic ]int )
    append( & first_layer, 1 )
    append( & branch_nums, first_layer )
    
    for i in 0 ..< opts.num_layers {
        num_branches := fib[ i + 2 ]
        num_parents := 0
        for n in branch_nums[ len( branch_nums ) - 1 ] {
            
            num_parents += n
        }
        
        base := num_branches / num_parents
        diff := num_branches - base * num_parents
        
        current_nums := make( [ dynamic ]int, num_parents )
        for j in 0 ..< num_parents {
            
            current_nums[ j ] = base + 1 if j < diff else base
        }
        
        append( & branch_nums, current_nums )
    }
    
    initial_width := int( opts.initial_len ) / 5
    initial_width = clamp( initial_width, 0, MAX_INITIAL_WIDTH )
    initial_angle := rand.float64( ) * ANGLE_STD_DEV * 2 - ANGLE_STD_DEV
    
    draw_box( win, root_x, root_y )
    draw_tree_base( win, root_x, initial_width )
    
    draw_fib_branch( win, f64( root_x ), f64( root_y ), 1, 0, opts.initial_len,
                     f64( initial_width ), initial_angle, opts, &branch_nums )
}

draw_fib_branch :: proc ( win         : ^Window,
                          x           : f64,
                          y           : f64,
                          layer_inx   : int,
                          branch_inx  : int,
                          length      : f64,
                          width       : f64,
                          theta       : f64,
                          opts        : Options,
                          branch_nums : ^[ dynamic ][ dynamic ]int ) {
    
    if layer_inx > opts.num_layers {
    
        draw_leaves( win, x, y, opts )
        return
    }
    
    end_x, end_y := get_end_coords( x, y, length, theta )
    draw_line( win, x, y, end_x, end_y, BRANCH_COLOUR, int( math.round( width ) ) )
    
    sign := 1
    num_branches := branch_nums[ layer_inx ][ branch_inx ]
    new_width := max( 1, width - 1 )
    
    branch_x, branch_y := get_end_coords( x, y, length, theta )
    
    for i in 0 ..< num_branches {
        
        angle     := rand.float64( ) * ANGLE_STD_DEV * 2 - ANGLE_STD_DEV + opts.angle_mean
        new_theta := theta + f64( sign ) * angle
        new_len   := length * LEN_SCALE
        
        draw_fib_branch( win, branch_x, branch_y, layer_inx + 1, branch_inx + i,
                         new_len, new_width, new_theta, opts, branch_nums )
        sign *= -1
    }
}

// Offset Fibonacci Tree
draw_offset_fib_tree :: proc ( win    : ^Window,
                               root_x : int,
                               root_y : int,
                               opts   : Options ) {
    
    fib := make( [ dynamic ]int )
    defer delete( fib )
    
    append( & fib, 1, 1 )
    for _ in 0 ..< opts.num_layers {
        
        append( & fib, fib[ len( fib ) - 1 ] + fib[ len( fib ) - 2 ] )
    }
    
    branch_nums := make( [ dynamic ][ dynamic ]int )
    defer {
        
        for bn in branch_nums {
        
            delete( bn )
        }
        delete( branch_nums )
    }
    
    first_layer := make( [ dynamic ]int )
    append( & first_layer, 1 )
    append( & branch_nums, first_layer )
    
    for i in 0 ..< opts.num_layers {
        
        num_branches := fib[ i + 2 ]
        num_parents  := 0
        for n in branch_nums[ len( branch_nums ) - 1 ] {
            
            num_parents += n
        }
        
        base := num_branches / num_parents
        diff := num_branches - base * num_parents
        
        current_nums := make( [ dynamic ]int, num_parents )
        for j in 0 ..< num_parents {
            
            current_nums[ j ] = base + 1 if j < diff else base
        }
        
        append( & branch_nums, current_nums )
    }
    
    initial_width := int( opts.initial_len ) / 5
    initial_width = clamp( initial_width, 0, MAX_INITIAL_WIDTH )
    initial_angle := rand.float64( ) * ANGLE_STD_DEV * 2 - ANGLE_STD_DEV
    
    draw_box( win, root_x, root_y )
    draw_tree_base( win, root_x, initial_width )
    
    draw_offset_fib_branch( win, f64( root_x ), f64( root_y ), 1, 0, opts.initial_len,
                            f64( initial_width ), initial_angle, opts, &branch_nums ) 
}

draw_offset_fib_branch :: proc ( win         : ^Window,
                                 x           : f64,
                                 y           : f64, 
                                 layer_inx   : int,
                                 branch_inx  : int,
                                 length      : f64,
                                 width       : f64,
                                 theta       : f64,
                                 opts        : Options,
                                 branch_nums : ^[ dynamic ][ dynamic ]int ) {
                                    
    if layer_inx > opts.num_layers {
        
        draw_leaves( win, x, y, opts )
        return
    }
    
    end_x, end_y := get_end_coords( x, y, length, theta )
    draw_line( win, x, y, end_x, end_y, BRANCH_COLOUR, int( math.round( width ) ) )
    
    sign := 1
    num_branches := branch_nums[ layer_inx ][ branch_inx ]
    step       := length / f64( num_branches ) if num_branches != 0 else 0
    new_width  := max( 1, width - 1 )
    new_length := length * LEN_SCALE
    
    for i in 0 ..< num_branches {
        
        dist_up_branch := f64( i + 1 ) * step
        new_theta := theta + f64( sign ) * ( rand.float64( ) * ANGLE_STD_DEV * 2 - ANGLE_STD_DEV + opts.angle_mean )
        
        branch_x, branch_y := get_end_coords( x, y, dist_up_branch, theta )
        draw_offset_fib_branch( win, branch_x, branch_y, layer_inx + 1, branch_inx + i,
                                new_length, new_width, new_theta, opts, branch_nums )
        
        sign *= -1
    }
}

// Random Offset Fibonacci Tree
GROW_END_THRESHOLD :: 0.5
NON_END_MIN        :: 0.3
NON_END_MAX        :: 0.9

draw_random_offset_fib_tree :: proc ( win    : ^Window,
                                      root_x : int,
                                      root_y : int,
                                      opts   : Options ) {
    
    fib := make( [ dynamic ]int )
    defer delete( fib )
    
    append( & fib, 1, 1 )
    for _ in 0 ..< opts.num_layers {
        
        append( & fib, fib[ len( fib ) - 1 ] + fib[ len( fib ) - 2 ] )
    }
    
    branch_nums := make( [ dynamic ][ dynamic ]int )
    defer {
        
        for bn in branch_nums {
            
            delete( bn )
        }
        delete( branch_nums )
    }
    
    first_layer := make( [ dynamic ]int )
    append( & first_layer, 1 )
    append( & branch_nums, first_layer )
    
    for i in 0 ..< opts.num_layers {
        
        num_branches := fib[ i + 2 ]
        num_parents  := 0
        for n in branch_nums[ len( branch_nums ) - 1 ] {
            num_parents += n
        }
        
        base := num_branches / num_parents
        diff := num_branches - base * num_parents
        
        current_nums := make( [ dynamic ]int, num_parents )
        for j in 0 ..< num_parents {
            
            current_nums[ j ] = base + 1 if j < diff else base
        }
        
        append( & branch_nums, current_nums )
    }
    
    initial_width := int( opts.initial_len ) / 5
    initial_width = clamp( initial_width, 0, MAX_INITIAL_WIDTH )
    initial_angle := rand.float64( ) * ANGLE_STD_DEV * 2 - ANGLE_STD_DEV
    
    draw_box( win, root_x, root_y )
    draw_tree_base( win, root_x, initial_width )
    
    draw_random_offset_fib_branch( win, f64( root_x ), f64( root_y ), 1, 0, opts.initial_len,
                                   f64( initial_width ), initial_angle, opts, &branch_nums )
}

draw_random_offset_fib_branch :: proc ( win : ^Window,
                                        x           : f64,
                                        y           : f64,
                                        layer_inx   : int,
                                        branch_inx  : int,
                                        length      : f64,
                                        width       : f64,
                                        theta       : f64,
                                        opts        : Options,
                                        branch_nums : ^[ dynamic ][ dynamic ]int ) {

    if layer_inx > opts.num_layers {

        draw_leaves( win, x, y, opts )
        return
    }
    
    end_x, end_y := get_end_coords( x, y, length, theta )
    draw_line( win, x, y, end_x, end_y, BRANCH_COLOUR, int( math.round( width ) ) )
    
    sign := 1
    num_branches := branch_nums[ layer_inx ][ branch_inx ]
    new_width    := max( 1, width - 1 )
    new_length   := length * LEN_SCALE
    
    need_leaves := true
    for i in 0 ..< num_branches {
        
        grow_at_end := rand.float64( ) < GROW_END_THRESHOLD
        
        dist_up_branch : f64
        if grow_at_end {
            
            need_leaves    = false
            dist_up_branch = length
        } else {
            
            dist_up_branch = rand.float64( ) * ( length * NON_END_MAX - length * NON_END_MIN ) + length * NON_END_MIN
        }
        
        new_theta := theta + f64( sign ) * ( rand.float64( ) * ANGLE_STD_DEV * 2 - ANGLE_STD_DEV + opts.angle_mean )
        
        branch_x, branch_y := get_end_coords( x, y, dist_up_branch, theta )
        draw_random_offset_fib_branch( win, branch_x, branch_y, layer_inx + 1, branch_inx + i,
                                       new_length, new_width, new_theta, opts, branch_nums )
        
        sign *= -1
    }
    
    if need_leaves {
        
        end_pos_x, end_pos_y := get_end_coords( x, y, length, theta )
        draw_leaves( win, end_pos_x, end_pos_y, opts )
    }
}
