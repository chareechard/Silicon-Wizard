`default_nettype none

module tt_um_example (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    wire full;
    wire empty;

    assign uio_oe  = 8'b0000_1100;
    assign uio_out = {4'b0000, empty, full, 2'b00};

    sync_fifo u_fifo (
        .clk     (clk),
        .rst_n   (rst_n),
        .wr_en   (uio_in[0]),
        .wr_data (ui_in),
        .rd_en   (uio_in[1]),
        .rd_data (uo_out),
        .full    (full),
        .empty   (empty)
    );

    wire _unused = &{ena, uio_in[7:2], 1'b0};

endmodule

module sync_fifo (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       wr_en,
    input  wire [7:0] wr_data,
    input  wire       rd_en,
    output reg  [7:0] rd_data,
    output wire       full,
    output wire       empty
);

    reg [7:0] mem [0:7];
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;
    reg [3:0] count;

    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    wire valid_wr = wr_en && !full;
    wire valid_rd = rd_en && !empty;

    always @(posedge clk) begin
        if (!rst_n) begin
            wr_ptr  <= 3'd0;
            rd_ptr  <= 3'd0;
            count   <= 4'd0;
            rd_data <= 8'd0;
        end else begin
            if (valid_wr) begin
                mem[wr_ptr] <= wr_data;
                wr_ptr      <= wr_ptr + 3'd1;
            end

            if (valid_rd) begin
                rd_data <= mem[rd_ptr];
                rd_ptr  <= rd_ptr + 3'd1;
            end

            case ({valid_wr, valid_rd})
                2'b10:   count <= count + 4'd1;
                2'b01:   count <= count - 4'd1;
                default: count <= count;
            endcase
        end
    end

endmodule
