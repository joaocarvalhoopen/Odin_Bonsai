// Odin_Bonzai
// This is a port of PyBonsai program to Odin.
// Its a port from PyBonzai  from  Ben-Edwards44 - PyBonsai https://github.com/Ben-Edwards44/PyBonsai
// It has the same funcionality.
// It's really beautifull to see the animations of those trees grow,
// specially if the terminal is emulating the old green VT100 terminals in terms of colors.

package main

import "core:fmt"
import "core:math"
import "core:math/rand"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:time"

VERSION :: "1.2.2"
DESC :: "Odin_Bonsai procedurally generates ASCII art trees in your terminal. Its a port from PyBonzai  from  Ben-Edwards44 - PyBonsai https://github.com/Ben-Edwards44/PyBonsai"

Options :: struct {
    
    num_layers    : int,
    initial_len   : f64,
    angle_mean    : f64,
    leaf_len      : int,
    instant       : bool,
    wait_time     : f64,
    branch_chars  : string,
    leaf_chars    : string,
    window_width  : int,
    window_height : int,
    fixed_window  : bool,
    tree_type     : int,
    user_set_type : bool,
}

default_options :: proc( ) -> Options {
    
    return Options{
        
        num_layers    = 8,
        initial_len   = 15,
        angle_mean    = math.to_radians( f64( 40 ) ),
        leaf_len      = 4,
        instant       = false,
        wait_time     = 0,
        branch_chars  = "~;:=",
        leaf_chars    = "&%#@",
        window_width  = 80,
        window_height = 25,
        fixed_window  = false,
        tree_type     = rand.int_max( 4 ),
        user_set_type = false,
    }
}

parse_args :: proc ( opts: ^Options ) {
    
    args := os.args[ 1 : ]
    
    for i := 0; i < len( args ); i += 1 {
        
        arg := args[ i ]
        
        if strings.has_prefix( arg, "-" ) {
            
            value : string
            if i + 1 < len( args ) && !strings.has_prefix( args[ i + 1 ], "-" ) {
                
                value = args[ i + 1 ]
                i += 1
            }
            
            switch arg {
            
            case "-h", "--help" :
                
                print_help( )
                os.exit( 0 )
                
            case "--version" :
                
                fmt.printf( "OdinBonsai version %s\n", VERSION )
                os.exit( 0 )
                
            case "-s", "--seed" :
                
                if value != "" {
                
                    seed, _ := strconv.parse_i64( value )
                    rand.reset( u64( seed ) )
                    if !opts.user_set_type {
                
                        opts.tree_type = rand.int_max( 4 )
                    }
                }
                
            case "-i", "--instant" :
                
                opts.instant = true
                
            case "-w", "--wait" :
                
                if value != "" {
                
                    opts.wait_time, _ = strconv.parse_f64( value )
                }
                
            case "-c", "--branch-chars" :
                
                if value != "" {
                
                    opts.branch_chars = value
                }
                
            case "-C", "--leaf-chars" :
                
                if value != "" {
                    
                    opts.leaf_chars = value
                }
                
            case "-x", "--width" :
                
                if value != "" {
                
                    opts.window_width, _ = strconv.parse_int( value )
                }
                
            case "-y", "--height" :
                
                if value != "" {
                
                    opts.window_height, _ = strconv.parse_int( value )
                }
                
            case "-t", "--type" :
                
                if value != "" {
                    
                    opts.tree_type, _ = strconv.parse_int( value )
                    opts.user_set_type = true
                }
                
            case "-S", "--start-len" :
                
                if value != "" {
                
                    len, _ := strconv.parse_int( value )
                    opts.initial_len = f64( len )
                }
                
            case "-L", "--leaf-len" :
                
                if value != "" {
                    
                    opts.leaf_len, _ = strconv.parse_int( value )
                }
                
            case "-l", "--layers" :
                
                if value != "" {
                    
                    opts.num_layers, _ = strconv.parse_int( value )
                }
                
            case "-a", "--angle" :
                
                if value != "" {
                    
                    angle, _ := strconv.parse_int( value )
                    opts.angle_mean = math.to_radians( f64( angle ) )
                }
                
            case "-f", "--fixed-window" :
                
                opts.fixed_window = true
            }
        }
    }
}

print_help :: proc ( ) {
    
    fmt.printf( "USAGE: odin_bonsai [OPTION]...\n\n" )
    fmt.printf( "%s\n\n", DESC )
    fmt.println( "OPTIONS:" )
    fmt.println( "    -h, --help            display help" )
    fmt.println( "        --version         display version" )
    fmt.println( "    -s, --seed            seed for the random number generator" )
    fmt.println( "    -i, --instant         instant mode: display finished tree immediately" )
    fmt.println( "    -w, --wait            time delay between drawing characters [default 0]" )
    fmt.println( "    -c, --branch-chars    string of chars randomly chosen for branches [default \"~;:=\"]" )
    fmt.println( "    -C, --leaf-chars      string of chars randomly chosen for leaves [default \"&%#@\"]" )
    fmt.println( "    -x, --width           maximum width of the tree [default 80]" )
    fmt.println( "    -y, --height          maximum height of the tree [default 25]" )
    fmt.println( "    -t, --type            tree type: integer between 0 and 3 inclusive [default random]" )
    fmt.println( "    -S, --start-len       length of the root branch [default 15]" )
    fmt.println( "    -L, --leaf-len        length of each leaf [default 4]" )
    fmt.println( "    -l, --layers          number of branch layers [default 8]" )
    fmt.println( "    -a, --angle           mean angle of branches to their parent, in degrees [default 40]" )
    fmt.println( "    -f, --fixed-window    do not allow window height to increase" )
}

main :: proc ( ) {
    opts := default_options( )
    parse_args( & opts )
    
    window := make_window( opts.window_width, opts.window_height, opts )
    defer destroy_window( & window )
    
    root_x := window.width / 2
    root_y := BOX_HEIGHT + 4
    root_y = root_y + root_y % 2
    
    switch opts.tree_type {
    
    case 0:
        
        draw_classic_tree( & window, root_x, root_y, opts )
        
    case 1:
        
        draw_fibonacci_tree( & window, root_x, root_y, opts )
        
    case 2:
        
        draw_offset_fib_tree( & window, root_x, root_y, opts )
        
    case:
        
        draw_random_offset_fib_tree( & window, root_x, root_y, opts )
        
    }
    
    draw_window( & window )
    reset_cursor( & window )
}
