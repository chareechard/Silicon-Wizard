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


module dot_product #(
    parameter DATA_WIDTH = 8,
    parameter ACC_WIDTH = 18
)(
    input wire clk,
    input wire rst,
    input wire s,

    input wire [31:0] X_bus,
    input wire [31:0] W_bus,

    output wire S2,
    output wire S1,
    output wire S0,

    output wire N2,
    output wire N1,
    output wire N0,

    output reg sel1,
    output reg sel0,

    output wire en,
    output wire done,
    output wire clr,

    output reg signed [ACC_WIDTH-1:0] Y
);

    // STATE DEFINITIONS
    localparam IDLE = 3'b000;
    localparam ST1  = 3'b001;
    localparam ST2  = 3'b010;
    localparam ST3  = 3'b011;
    localparam ST4  = 3'b100;
    localparam ST5  = 3'b101;

    reg [2:0] state, next_state;

    // PRESENT STATE OUTPUTS
    assign S2 = state[2];
    assign S1 = state[1];
    assign S0 = state[0];

    // NEXT STATE OUTPUTS
    assign N2 = next_state[2];
    assign N1 = next_state[1];
    assign N0 = next_state[0];

    // NEXT STATE LOGIC
    always @(*) begin
        case (state)

            IDLE:
                if (s)
                    next_state = ST1;
                else
                    next_state = IDLE;

            ST1: next_state = ST2;
            ST2: next_state = ST3;
            ST3: next_state = ST4;
            ST4: next_state = ST5;
            ST5: next_state = IDLE;

            default: next_state = IDLE;

        endcase
    end

    // STATE REGISTER
    always @(posedge clk) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    // SEL1 AND SEL0 CONTROL LOGIC
    always @(*) begin
        case (state)

            IDLE: begin
                sel1 = 1'b0;
                sel0 = 1'b0;
            end

            ST1: begin
                sel1 = 1'b0;
                sel0 = 1'b0;
            end

            ST2: begin
                sel1 = 1'b0;
                sel0 = 1'b1;
            end

            ST3: begin
                sel1 = 1'b1;
                sel0 = 1'b0;
            end

            ST4: begin
                sel1 = 1'b1;
                sel0 = 1'b1;
            end

            ST5: begin
                sel1 = 1'b0;
                sel0 = 1'b0;
            end

            default: begin
                sel1 = 1'b0;
                sel0 = 1'b0;
            end

        endcase
    end

    // CONTROL OUTPUTS
    assign en = (state == ST1 || state == ST2 ||
                 state == ST3 || state == ST4);

    assign done = (state == ST5);

    assign clr = (state == IDLE);

    // DATAPATH REGISTERS
    reg signed [DATA_WIDTH-1:0] X_reg, W_reg;

    reg signed [ACC_WIDTH-1:0] accumulator;

    wire signed [2*DATA_WIDTH-1:0] product;

    wire signed [ACC_WIDTH-1:0] product_extended;

    // INPUT AND WEIGHT SELECTION
    always @(*) begin
        case ({sel1, sel0})

            2'b00: begin
                X_reg = X_bus[7:0];
                W_reg = W_bus[7:0];
            end

            2'b01: begin
                X_reg = X_bus[15:8];
                W_reg = W_bus[15:8];
            end

            2'b10: begin
                X_reg = X_bus[23:16];
                W_reg = W_bus[23:16];
            end

            2'b11: begin
                X_reg = X_bus[31:24];
                W_reg = W_bus[31:24];
            end

            default: begin
                X_reg = 0;
                W_reg = 0;
            end

        endcase
    end

    // MULTIPLIER
    assign product = X_reg * W_reg;

    // SIGN EXTENSION
    assign product_extended =
        {{(ACC_WIDTH-2*DATA_WIDTH)
          {product[2*DATA_WIDTH-1]}}, product};

    // ACCUMULATOR
    always @(posedge clk) begin

        if (rst) begin
            accumulator <= 0;
            Y <= 0;
        end

        else if (clr) begin
            accumulator <= 0;
        end

        else if (en) begin

            accumulator <= accumulator + product_extended;

            if (state == ST4) begin
                Y <= accumulator + product_extended;
            end

        end

    end

endmodule
