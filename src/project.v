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
