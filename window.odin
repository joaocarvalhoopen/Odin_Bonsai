package main

import "core:fmt"
import "core:math"
import "core:math/rand"
import "core:strings"
import "core:time"

CHAR_WIDTH      :: 1
CHAR_HEIGHT     :: 2
BACKGROUND_CHAR :: " "
CHAR_THRESHOLD  :: 0.3

END_COLOUR  :: "\033[00m"
HIDE_CURSOR :: "\033[?25l"
SHOW_CURSOR :: "\033[?25h"

RGB :: struct {
    
    r : int,
    g : int,
    b : int,
}

ColourRange :: struct {
    
    r_min, r_max: int,
    g_min, g_max: int,
    b_min, b_max: int,
}

Window :: struct {
    
    width   : int,
    height  : int,
    chars   : [ dynamic ][ dynamic ]string,
    options : Options,
}

make_window :: proc ( width  : int,
                      height : int,
                      opts   : Options ) -> 
                      Window {
                          
    win : Window
    win.width   = width
    win.height  = height
    win.options = opts
    
    win.chars = make( [ dynamic ][ dynamic ]string, height )
    for i in 0 ..< height {
        
        win.chars[ i ] = make( [ dynamic ]string, width )
        for j in 0 ..< width {
            
            win.chars[ i ][ j ] = BACKGROUND_CHAR
        }
    }
    
    return win
}

destroy_window :: proc ( win : ^Window ) {
    
    for i in 0 ..< len( win.chars ) {
        
        delete( win.chars[ i ] )
    }
    delete( win.chars )
}

colour_char :: proc ( char    : string,
                      r, g, b : int ) -> 
                      string {
                          
    return fmt.aprintf( "\033[38;2;%d;%d;%dm%s%s", r, g, b, char, END_COLOUR )
}

plane_to_screen :: proc ( win : ^Window,
                          x   : f64,
                          y   : f64 ) -> 
                        ( int,
                          int ) {
                            
    scaled_x := x / f64( CHAR_WIDTH )
    scaled_y := y / f64( CHAR_HEIGHT )
    
    inx1 := int( math.round( f64( win.height ) - scaled_y ) )
    inx2 := int( math.round( scaled_x ) )
    
    return inx1, inx2
}

screen_to_plane :: proc ( win : ^Window,
                          x   : int,
                          y   : int ) -> 
                        ( f64,
                          f64 ) {
                              
    swapped_x := f64( y )
    swapped_y := f64( win.height - x )
    
    scaled_x := swapped_x * f64( CHAR_WIDTH )
    scaled_y := swapped_y * f64( CHAR_HEIGHT )
    
    return scaled_x, scaled_y
}

increase_height :: proc ( win          : ^Window,
                          delta_height : int ) -> 
                          bool {
                              
    if win.options.fixed_window {
        
        return false
    }
    
    win.height += delta_height
    
    for _ in 0 ..< delta_height {
        
        new_row := make( [ dynamic ]string, win.width )
        for j in 0 ..< win.width {
            
            new_row[ j ] = BACKGROUND_CHAR
        }
        inject_at( & win.chars, 0, new_row )
    }
    
    return true
}

set_char_instant :: proc ( win              : ^Window, 
                           x                : f64,
                           y                : f64,
                           char             : string,
                           colour           : RGB,
                           is_screen_coords : bool ) {
                               
    ix, iy: int
    
    if is_screen_coords {
        
        ix = int( x )
        iy = int( y )
    } else {
        
        ix, iy = plane_to_screen( win, x, y )
    }
    
    if ix < 0 {
        
        height_changed := increase_height( win, abs( ix ) )
        if height_changed {
            
            ix = 0
        }
    }
    
    if ix < 0 || ix >= win.height || iy < 0 || iy >= win.width {
        
        return
    }
    
    win.chars[ ix ][ iy ] = colour_char( char, colour.r, colour.g, colour.b )
}

set_char_wait :: proc ( win              : ^Window,
                        x                : f64,
                        y                : f64,
                        char             : string,
                        colour           : RGB,
                        is_screen_coords : bool,
                        wait_time        : f64 ) {
                            
    set_char_instant( win, x, y, char, colour, is_screen_coords )
    draw_window( win )
    time.sleep( time.Duration( wait_time * 1e9 ) )
}

get_line_char :: proc ( theta : f64 ) -> 
                        string {
    
    upper := math.PI / 2 * ( 2.0 / 3.0 )
    lower := math.PI / 2 * ( 1.0 / 3.0 )
    
    abs_theta := abs( theta )
    
    if abs_theta > upper {
        
        return "|"
    } else if abs_theta < lower {
        
        return "_"
    } else if theta > 0 {
        
        return "/"
    } else {
        
        return "\\"
    }
}

choose_colour :: proc ( colour_range : ColourRange ) ->
                        RGB {
                            
    return RGB{
        
        r = rand.int_max( colour_range.r_max - colour_range.r_min + 1 ) + colour_range.r_min,
        g = rand.int_max( colour_range.g_max - colour_range.g_min + 1 ) + colour_range.g_min,
        b = rand.int_max( colour_range.b_max - colour_range.b_min + 1 ) + colour_range.b_min,
    }
}

draw_line :: proc( win          : ^Window,
                   start_x      : f64,
                   start_y      : f64,
                   end_x        : f64,
                   end_y        : f64,
                   colour_range : ColourRange,
                   width        : int ) {
                       
    dx := end_x - start_x
    dy := end_y - start_y
    
    is_vertical := dx == 0
    m: f64
    theta: f64
    
    if is_vertical {
        
        theta = math.PI / 2
    } else {
        
        m = dy / dx
        theta = math.atan( m )
    }
    
    char := get_line_char( theta )
    
    start_ix, start_iy := plane_to_screen( win, start_x, start_y )
    end_ix, end_iy := plane_to_screen( win, end_x, end_y )
    
    if start_ix < 0 || end_ix < 0 {
        
        min_ix := min( start_ix, end_ix )
        if min_ix < 0 {
            
            increase_height( win, abs( min_ix ) )
        }
    }
    
    if is_vertical || abs(m) >= 1 {
        
        draw_steep_line( win, start_x, start_y, end_x, end_y, colour_range, width, char )
    } else {
        
        draw_shallow_line( win, start_x, start_y, end_x, end_y, colour_range, width, char )
    }
}

draw_steep_line :: proc ( win          : ^Window,
                          start_x      : f64,
                          start_y      : f64,
                          end_x        : f64,
                          end_y        : f64,
                          colour_range : ColourRange,
                          width        : int,
                          char         : string ) {
                              
    start_inx, _ := plane_to_screen( win, start_x, start_y )
    end_inx, _ := plane_to_screen( win, end_x, end_y )
    
    step := 1 if end_inx > start_inx else -1
    
    for inx1 := start_inx; step > 0 ? inx1 <= end_inx : inx1 >= end_inx; inx1 += step {
        
        dists := make( [ dynamic ][ 2 ]f64, win.width )
        defer delete( dists )
        
        for inx2 in 0 ..< win.width {
            
            x, y := screen_to_plane( win, inx1, inx2 )
            
            desired_x := start_x + ( end_x - start_x ) * ( y - start_y ) / ( end_y - start_y ) if end_y != start_y else start_x
            dist := abs( desired_x - x )
            
            dists[ inx2 ] = { dist, f64( inx2 ) }
        }
        
        bubble_sort( & dists )
        
        for i in 0 ..< min( width, len( dists ) ) {
            
            chosen_char := char
            if rand.float64( ) < CHAR_THRESHOLD {
                
                chosen_char = string( [ ]u8{ win.options.branch_chars[rand.int_max( len( win.options.branch_chars ) ) ] } )
            }
            
            colour := choose_colour( colour_range )
            
            if win.options.instant {
                
                set_char_instant( win, f64( inx1 ), dists[ i ][ 1 ], chosen_char, colour, true )
            } else {
                
                set_char_wait( win, f64( inx1 ), dists[ i ][ 1 ], chosen_char, colour, true, win.options.wait_time )
            }
        }
    }
}

draw_shallow_line :: proc ( win          : ^Window,
                            start_x      : f64,
                            start_y      : f64,
                            end_x        : f64,
                            end_y        : f64,
                            colour_range : ColourRange,
                            width        : int,
                            char         : string ) {
                                
    _, start_inx := plane_to_screen( win, start_x, start_y )
    _, end_inx := plane_to_screen( win, end_x, end_y )
    
    step := 1 if end_inx > start_inx else -1
    
    for inx2 := start_inx; step > 0 ? inx2 <= end_inx : inx2 >= end_inx; inx2 += step {
        
        dists := make( [ dynamic ][ 2 ]f64, win.height )
        defer delete( dists )
        
        for inx1 in 0 ..< win.height {
            
            x, y := screen_to_plane( win, inx1, inx2 )
            
            desired_y := start_y + ( end_y - start_y ) * ( x - start_x ) / ( end_x - start_x ) if end_x != start_x else start_y
            dist := abs( desired_y - y )
            
            dists[ inx1 ] = { dist, f64( inx1 ) }
        }
        
        bubble_sort( & dists )
        
        for i in 0 ..< min( width, len( dists ) ) {
            
            chosen_char := char
            if rand.float64( ) < CHAR_THRESHOLD {
                
                chosen_char = string( [ ]u8{ win.options.branch_chars[rand.int_max( len( win.options.branch_chars ) ) ] } )
            }
            
            colour := choose_colour( colour_range )
            
            if win.options.instant {
                
                set_char_instant( win, dists[ i ][ 1 ], f64( inx2 ), chosen_char, colour, true )
            } else {
                
                set_char_wait( win, dists[ i ][ 1 ], f64( inx2 ), chosen_char, colour, true, win.options.wait_time )
            }
        }
    }
}

bubble_sort :: proc ( arr: ^[ dynamic ][ 2 ]f64 ) {
    
    n := len(arr)
    for i in 0 ..< n {
        
        for j in 0 ..< n - i - 1 {
            
            if arr[ j ][ 0 ] > arr[ j + 1 ][ 0 ] {
                
                arr[ j ], arr[ j + 1 ] = arr[ j + 1 ], arr[ j ]
            }
        }
    }
}

draw_window :: proc ( win : ^Window ) {
    
    fmt.print( HIDE_CURSOR )
    
    for i in 0 ..< len( win.chars ) {
        
        for j in 0 ..< len( win.chars[ i ] ) {
            
            fmt.print( win.chars[ i ][ j ] )
        }
        fmt.println( )
    }
    
    fmt.printf( "\033[%dA", win.height )
    fmt.print( SHOW_CURSOR )
}

reset_cursor :: proc ( win : ^Window ) {
    
    fmt.printf( "\033[%dB", win.height )
}
