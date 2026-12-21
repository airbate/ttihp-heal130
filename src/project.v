`default_nettype none
// tt_um_airbate_heal130 -- HEAL-130 zero-SRAM streaming Boolean engine with on-chip
// stuck-at fault injection and a 1,280-bit edge-triggered DFF self-healing
// cortex (v2.1 red-team hardened).
//
// 24-pin Tiny Tapeout protocol:
//   ui_in[7:0]   data bus: stream frame bytes / scan bit (ui_in[0]) / fault byte
//                ui_in[1] = scan TRAILER select (expected_misr ops) in SCAN mode
//   uio_in[1:0]  mode: 00 STREAM_EVAL, 01 SCAN_CFG, 10 FAULT_INJECT, 11 BIST
//   uio_in[2]    go: start pulse (STREAM/BIST); with uio_in[3] selects SCAN op
//   uio_in[3]    aux: fault_cfg[15:8] strobe (FAULT); SCAN op bit 1;
//                hub-probe hold in STREAM result state
//   SCAN_CFG ops on {uio_in[3], uio_in[2]} (accepted ONLY in S_IDLE; with
//   ui_in[1]=1 they target the 16-bit expected_misr trailer instead):
//     00 shift-out (staging serial out on uio_out[4])
//     01 shift-in  (ui_in[0] -> 80-bit staging register)
//     10 load      (staging -> cfg_sr[1199:0] injection / expected_misr <= st[15:0])
//     11 rotate+capture (cfg chunk -> staging / expected_misr -> staging MSBs)
//   uo_out[7:0]  STREAM result: {alert, conf[2:0], class[3:0]}; while aux=1 in
//                the STREAM result state: 20 hub-probe bytes (hub_feat[159:0]);
//                BIST result: misr low/high byte; FAULT: fault_cfg[7:0]
//   uio_out[4]   scan readback bit (staging MSB) in SCAN mode
//   uio_out[5]   done   uio_out[6] busy   uio_out[7] bist_pass
//   uio_oe       8'hF0 (upper nibble driven)
//
// PROTOCOL HARDENING (v2.1): when ena=0 there are ZERO state transitions,
// ZERO counter accumulations, ZERO scan shifts and ZERO fault_cfg writes.
// Mode-pin glitches to SCAN/FAULT/BIST during S_LOAD/S_EVAL are ignored
// (all configuration & fault operations require ena && S_IDLE).
module tt_um_airbate_heal130 (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    localparam [1:0] M_STREAM = 2'd0;
    localparam [1:0] M_SCAN   = 2'd1;
    localparam [1:0] M_FAULT  = 2'd2;
    localparam [1:0] M_BIST   = 2'd3;
    localparam [2:0] S_IDLE   = 3'd0;
    localparam [2:0] S_LOAD   = 3'd1;
    localparam [2:0] S_EVAL   = 3'd2;
    localparam [2:0] S_RESULT = 3'd3;

    wire [1:0] mode = uio_in[1:0];
    wire go = uio_in[2];
    wire aux = uio_in[3];
    wire tsel = ui_in[1];
    reg go_d;

    reg [2:0]   state;
    reg [5:0]   load_cnt;
    reg [3:0]   eval_cnt;
    reg         bist_mode;
    reg         bist_frame;
    reg         bist_hi;
    reg [255:0] frame_buf;
    reg [15:0]  fault_cfg;
    reg [15:0]  lfsr;
    reg [15:0]  misr;
    reg [15:0]  expected_misr;   // Fix 2: programmable BIST golden signature
    reg [4:0]   probe_cnt;       // Fix 3: 20-byte hub probe counter

    wire start_pulse = go & ~go_d;
    wire scan_mode = (mode == M_SCAN);
    wire fault_mode = (mode == M_FAULT);
    // Fix 1: ALL config/trailer/fault operations strictly ena && S_IDLE
    wire scan_idle = ena & scan_mode & (state == S_IDLE);
    wire cfg_shift_in  = scan_idle & go & ~aux;
    wire cfg_shift_out = scan_idle & ~go & ~aux;
    wire cfg_load      = scan_idle & aux & ~go & ~tsel;
    wire cfg_rot_cap   = scan_idle & aux & go & ~tsel;
    wire cfg_trailer_load = scan_idle & aux & ~go & tsel;
    wire cfg_trailer_cap  = scan_idle & aux & go & tsel;
    wire eval_en = ena & (state == S_EVAL);
    wire cnt_clear = ena & (state == S_LOAD) & (load_cnt == 6'd31);
    wire [3:0] slice_sel = eval_cnt;
    wire probe_active = ena & (state == S_RESULT) & (mode == M_STREAM) & aux;

    // ---- backbone (observable cone) + 16 boundary hooks on hub wires ----
    wire [159:0] hub_raw;
    wire [15:0]  bhook_c0, bhook_c1, bhook_cf;
    backbone_core u_backbone (
        .pix(frame_buf),
        .fault_cfg(fault_cfg),
        .hub_feat(hub_raw),
        .bhook_c0(bhook_c0),
        .bhook_c1(bhook_c1),
        .bhook_cf(bhook_cf)
    );
    wire [159:0] hub_feat;
    assign hub_feat[0] = hub_raw[0];
    assign hub_feat[1] = hub_raw[1];
    assign hub_feat[2] = hub_raw[2];
    assign hub_feat[3] = hub_raw[3];
    assign hub_feat[4] = hub_raw[4];
    assign hub_feat[5] = hub_raw[5];
    assign hub_feat[6] = hub_raw[6];
    assign hub_feat[7] = ((hub_raw[7] & ~bhook_c0[4]) | bhook_c1[4]) ^ bhook_cf[4];
    assign hub_feat[8] = ((hub_raw[8] & ~bhook_c0[10]) | bhook_c1[10]) ^ bhook_cf[10];
    assign hub_feat[9] = ((hub_raw[9] & ~bhook_c0[11]) | bhook_c1[11]) ^ bhook_cf[11];
    assign hub_feat[10] = hub_raw[10];
    assign hub_feat[11] = hub_raw[11];
    assign hub_feat[12] = hub_raw[12];
    assign hub_feat[13] = hub_raw[13];
    assign hub_feat[14] = hub_raw[14];
    assign hub_feat[15] = ((hub_raw[15] & ~bhook_c0[12]) | bhook_c1[12]) ^ bhook_cf[12];
    assign hub_feat[16] = hub_raw[16];
    assign hub_feat[17] = hub_raw[17];
    assign hub_feat[18] = hub_raw[18];
    assign hub_feat[19] = hub_raw[19];
    assign hub_feat[20] = hub_raw[20];
    assign hub_feat[21] = hub_raw[21];
    assign hub_feat[22] = hub_raw[22];
    assign hub_feat[23] = hub_raw[23];
    assign hub_feat[24] = hub_raw[24];
    assign hub_feat[25] = hub_raw[25];
    assign hub_feat[26] = hub_raw[26];
    assign hub_feat[27] = hub_raw[27];
    assign hub_feat[28] = hub_raw[28];
    assign hub_feat[29] = hub_raw[29];
    assign hub_feat[30] = ((hub_raw[30] & ~bhook_c0[0]) | bhook_c1[0]) ^ bhook_cf[0];
    assign hub_feat[31] = hub_raw[31];
    assign hub_feat[32] = hub_raw[32];
    assign hub_feat[33] = hub_raw[33];
    assign hub_feat[34] = hub_raw[34];
    assign hub_feat[35] = hub_raw[35];
    assign hub_feat[36] = hub_raw[36];
    assign hub_feat[37] = hub_raw[37];
    assign hub_feat[38] = hub_raw[38];
    assign hub_feat[39] = hub_raw[39];
    assign hub_feat[40] = hub_raw[40];
    assign hub_feat[41] = hub_raw[41];
    assign hub_feat[42] = hub_raw[42];
    assign hub_feat[43] = hub_raw[43];
    assign hub_feat[44] = hub_raw[44];
    assign hub_feat[45] = hub_raw[45];
    assign hub_feat[46] = hub_raw[46];
    assign hub_feat[47] = hub_raw[47];
    assign hub_feat[48] = hub_raw[48];
    assign hub_feat[49] = hub_raw[49];
    assign hub_feat[50] = hub_raw[50];
    assign hub_feat[51] = hub_raw[51];
    assign hub_feat[52] = hub_raw[52];
    assign hub_feat[53] = hub_raw[53];
    assign hub_feat[54] = hub_raw[54];
    assign hub_feat[55] = ((hub_raw[55] & ~bhook_c0[5]) | bhook_c1[5]) ^ bhook_cf[5];
    assign hub_feat[56] = hub_raw[56];
    assign hub_feat[57] = ((hub_raw[57] & ~bhook_c0[13]) | bhook_c1[13]) ^ bhook_cf[13];
    assign hub_feat[58] = hub_raw[58];
    assign hub_feat[59] = hub_raw[59];
    assign hub_feat[60] = hub_raw[60];
    assign hub_feat[61] = hub_raw[61];
    assign hub_feat[62] = hub_raw[62];
    assign hub_feat[63] = hub_raw[63];
    assign hub_feat[64] = hub_raw[64];
    assign hub_feat[65] = hub_raw[65];
    assign hub_feat[66] = hub_raw[66];
    assign hub_feat[67] = ((hub_raw[67] & ~bhook_c0[6]) | bhook_c1[6]) ^ bhook_cf[6];
    assign hub_feat[68] = hub_raw[68];
    assign hub_feat[69] = hub_raw[69];
    assign hub_feat[70] = hub_raw[70];
    assign hub_feat[71] = hub_raw[71];
    assign hub_feat[72] = hub_raw[72];
    assign hub_feat[73] = hub_raw[73];
    assign hub_feat[74] = hub_raw[74];
    assign hub_feat[75] = hub_raw[75];
    assign hub_feat[76] = hub_raw[76];
    assign hub_feat[77] = hub_raw[77];
    assign hub_feat[78] = hub_raw[78];
    assign hub_feat[79] = hub_raw[79];
    assign hub_feat[80] = hub_raw[80];
    assign hub_feat[81] = hub_raw[81];
    assign hub_feat[82] = hub_raw[82];
    assign hub_feat[83] = hub_raw[83];
    assign hub_feat[84] = hub_raw[84];
    assign hub_feat[85] = ((hub_raw[85] & ~bhook_c0[14]) | bhook_c1[14]) ^ bhook_cf[14];
    assign hub_feat[86] = hub_raw[86];
    assign hub_feat[87] = hub_raw[87];
    assign hub_feat[88] = hub_raw[88];
    assign hub_feat[89] = ((hub_raw[89] & ~bhook_c0[15]) | bhook_c1[15]) ^ bhook_cf[15];
    assign hub_feat[90] = hub_raw[90];
    assign hub_feat[91] = hub_raw[91];
    assign hub_feat[92] = hub_raw[92];
    assign hub_feat[93] = hub_raw[93];
    assign hub_feat[94] = hub_raw[94];
    assign hub_feat[95] = hub_raw[95];
    assign hub_feat[96] = hub_raw[96];
    assign hub_feat[97] = hub_raw[97];
    assign hub_feat[98] = hub_raw[98];
    assign hub_feat[99] = hub_raw[99];
    assign hub_feat[100] = hub_raw[100];
    assign hub_feat[101] = hub_raw[101];
    assign hub_feat[102] = hub_raw[102];
    assign hub_feat[103] = hub_raw[103];
    assign hub_feat[104] = hub_raw[104];
    assign hub_feat[105] = hub_raw[105];
    assign hub_feat[106] = hub_raw[106];
    assign hub_feat[107] = hub_raw[107];
    assign hub_feat[108] = hub_raw[108];
    assign hub_feat[109] = hub_raw[109];
    assign hub_feat[110] = hub_raw[110];
    assign hub_feat[111] = hub_raw[111];
    assign hub_feat[112] = hub_raw[112];
    assign hub_feat[113] = hub_raw[113];
    assign hub_feat[114] = hub_raw[114];
    assign hub_feat[115] = hub_raw[115];
    assign hub_feat[116] = hub_raw[116];
    assign hub_feat[117] = ((hub_raw[117] & ~bhook_c0[7]) | bhook_c1[7]) ^ bhook_cf[7];
    assign hub_feat[118] = hub_raw[118];
    assign hub_feat[119] = hub_raw[119];
    assign hub_feat[120] = ((hub_raw[120] & ~bhook_c0[1]) | bhook_c1[1]) ^ bhook_cf[1];
    assign hub_feat[121] = hub_raw[121];
    assign hub_feat[122] = hub_raw[122];
    assign hub_feat[123] = hub_raw[123];
    assign hub_feat[124] = hub_raw[124];
    assign hub_feat[125] = hub_raw[125];
    assign hub_feat[126] = hub_raw[126];
    assign hub_feat[127] = hub_raw[127];
    assign hub_feat[128] = hub_raw[128];
    assign hub_feat[129] = ((hub_raw[129] & ~bhook_c0[8]) | bhook_c1[8]) ^ bhook_cf[8];
    assign hub_feat[130] = hub_raw[130];
    assign hub_feat[131] = ((hub_raw[131] & ~bhook_c0[2]) | bhook_c1[2]) ^ bhook_cf[2];
    assign hub_feat[132] = hub_raw[132];
    assign hub_feat[133] = hub_raw[133];
    assign hub_feat[134] = hub_raw[134];
    assign hub_feat[135] = ((hub_raw[135] & ~bhook_c0[3]) | bhook_c1[3]) ^ bhook_cf[3];
    assign hub_feat[136] = hub_raw[136];
    assign hub_feat[137] = hub_raw[137];
    assign hub_feat[138] = hub_raw[138];
    assign hub_feat[139] = hub_raw[139];
    assign hub_feat[140] = hub_raw[140];
    assign hub_feat[141] = hub_raw[141];
    assign hub_feat[142] = hub_raw[142];
    assign hub_feat[143] = hub_raw[143];
    assign hub_feat[144] = hub_raw[144];
    assign hub_feat[145] = ((hub_raw[145] & ~bhook_c0[9]) | bhook_c1[9]) ^ bhook_cf[9];
    assign hub_feat[146] = hub_raw[146];
    assign hub_feat[147] = hub_raw[147];
    assign hub_feat[148] = hub_raw[148];
    assign hub_feat[149] = hub_raw[149];
    assign hub_feat[150] = hub_raw[150];
    assign hub_feat[151] = hub_raw[151];
    assign hub_feat[152] = hub_raw[152];
    assign hub_feat[153] = hub_raw[153];
    assign hub_feat[154] = hub_raw[154];
    assign hub_feat[155] = hub_raw[155];
    assign hub_feat[156] = hub_raw[156];
    assign hub_feat[157] = hub_raw[157];
    assign hub_feat[158] = hub_raw[158];
    assign hub_feat[159] = hub_raw[159];

    // ---- cortex (all sequential state gated by ena) ----
    wire scan_bit_out;
    wire [63:0] counters_next_flat;
    wire [7:0] cortex_result;
    wire [15:0] st_lo;
    heal_cortex u_cortex (
        .clk(clk),
        .rst_n(rst_n),
        .ena(ena),
        .cfg_shift_in(cfg_shift_in),
        .cfg_shift_out(cfg_shift_out),
        .cfg_load(cfg_load),
        .cfg_rot_cap(cfg_rot_cap),
        .cfg_bit_in(ui_in[0]),
        .eval_en(eval_en),
        .cnt_clear(cnt_clear),
        .slice_sel(slice_sel),
        .hub_feat(hub_feat),
        .st_lo(st_lo),
        .st_cap(cfg_trailer_cap),
        .st_cap_bits(expected_misr),
        .scan_bit_out(scan_bit_out),
        .counters_next_flat(counters_next_flat),
        .uo_result(cortex_result)
    );

    // ---- BIST LFSR + 16-bit MISR ----
    wire lfsr_fb = lfsr[15] ^ lfsr[13] ^ lfsr[12] ^ lfsr[10];
    wire [15:0] lfsr_next = {lfsr[14:0], lfsr_fb};
    wire [7:0] c_lo = counters_next_flat[7:0] ^ counters_next_flat[15:8] ^
                      counters_next_flat[23:16] ^ counters_next_flat[31:24];
    wire [7:0] c_hi = counters_next_flat[39:32] ^ counters_next_flat[47:40] ^
                      counters_next_flat[55:48] ^ counters_next_flat[63:56];
    wire [15:0] bist_hash = {c_hi, c_lo};
    wire [15:0] misr_rot = {misr[14:0], misr[15]};
    wire [15:0] misr_next = misr_rot ^ (misr[15] ? 16'hB400 : 16'h0000) ^ bist_hash;

    // ---- FSM ----
    wire start_ok = start_pulse & ((mode == M_STREAM) | (mode == M_BIST)) &
                    ((state == S_IDLE) | (state == S_RESULT));
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            load_cnt <= 6'd0;
            eval_cnt <= 4'd0;
            bist_mode <= 1'b0;
            bist_frame <= 1'b0;
            bist_hi <= 1'b0;
            frame_buf <= 256'd0;
            fault_cfg <= 16'd0;
            lfsr <= 16'hACE1;
            misr <= 16'd0;
            probe_cnt <= 5'd0;
            go_d <= 1'b0;
        end else if (ena) begin
            go_d <= go;
            if (probe_active) begin
                probe_cnt <= (probe_cnt == 5'd19) ? 5'd0 : probe_cnt + 5'd1;
            end
            // Fix 1: fault_cfg writes only when ena && S_IDLE
            if (fault_mode && (state == S_IDLE)) begin
                if (go) fault_cfg[7:0] <= ui_in;
                if (aux) fault_cfg[15:8] <= ui_in;
            end
            if (start_ok) begin
                state <= S_LOAD;
                load_cnt <= 6'd0;
                probe_cnt <= 5'd0;
                bist_mode <= (mode == M_BIST);
                bist_frame <= 1'b0;
                bist_hi <= 1'b0;
                if (mode == M_BIST) begin
                    lfsr <= 16'hACE1;
                    misr <= 16'd0;
                end
            end else if (state == S_LOAD) begin
                if (bist_mode) begin
                    frame_buf <= {frame_buf[247:0], lfsr[7:0]};
                    lfsr <= lfsr_next;
                end else begin
                    frame_buf <= {frame_buf[247:0], ui_in};
                end
                if (load_cnt == 6'd31) begin
                    state <= S_EVAL;
                    eval_cnt <= 4'd0;
                end else begin
                    load_cnt <= load_cnt + 6'd1;
                end
            end else if (state == S_EVAL) begin
                if (bist_mode) misr <= misr_next;
                if (eval_cnt == 4'd15) begin
                    if (bist_mode && !bist_frame) begin
                        bist_frame <= 1'b1;
                        load_cnt <= 6'd0;
                        state <= S_LOAD;
                    end else begin
                        bist_hi <= 1'b0;
                        state <= S_RESULT;
                    end
                end else begin
                    eval_cnt <= eval_cnt + 4'd1;
                end
            end else if (state == S_RESULT) begin
                if (bist_mode) begin
                    if (bist_hi) state <= S_IDLE;  // lo byte, hi byte, then idle
                    bist_hi <= ~bist_hi;
                end else if (!aux) begin
                    state <= S_IDLE;  // aux=1 holds S_RESULT for hub probing
                end
            end
        end
    end

    // ---- Fix 2: programmable expected_misr (scan trailer load) ----
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) expected_misr <= 16'h3AD2;
        else if (cfg_trailer_load) expected_misr <= st_lo;
    end

    // ---- outputs ----
    wire [7:0] hub_byte = hub_feat[{probe_cnt, 3'b000} +: 8];
    wire [7:0] bist_byte = bist_hi ? misr[15:8] : misr[7:0];
    assign uo_out = scan_mode ? 8'h00 :
                    fault_mode ? fault_cfg[7:0] :
                    probe_active ? hub_byte :
                    (state == S_RESULT) ? (bist_mode ? bist_byte : cortex_result) :
                    8'h00;
    assign uio_out = {
        (state == S_RESULT) & bist_mode & (misr == expected_misr),
        (state == S_LOAD) | (state == S_EVAL),
        (state == S_RESULT),
        (scan_mode ? scan_bit_out : 1'b0),
        4'h0
    };
    assign uio_oe = 8'hF0;
    wire _unused = &{1'b0, uio_in[7:4]};
endmodule
`default_nettype wire
