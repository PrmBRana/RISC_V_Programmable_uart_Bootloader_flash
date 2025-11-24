import cocotb
from cocotb.clock import Clock
from cocotbext.uart import UartSource, UartSink
from cocotb.triggers import RisingEdge, ClockCycles, with_timeout
from cocotb.utils import get_sim_time

@cocotb.test()
async def test_uart_bootloader(dut):
    """Test UART bootloader handshake: command 37, expect ACK or NACK."""
    
    # Start clock
    cocotb.start_soon(Clock(dut.clk, 20, units="ns").start())
    
    # Setup UART
    uart_source = UartSource(dut.rx, baud=115200)
    uart_sink   = UartSink(dut.tx, baud=115200)
    
    # Reset DUT
    dut._log.info("Resetting DUT...")
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 100)
    
    dut._log.info(f"Time after reset: {get_sim_time('ns')} ns")
    dut._log.info("Sending handshake command 0x25")
    
    # Send handshake command 37 (0x25)
    await uart_source.write([0x15])
    
    dut._log.info(f"Command sent at: {get_sim_time('ns')} ns")
    
    # Wait longer - adjust based on your design
    await ClockCycles(dut.clk, 15000)
    
    dut._log.info(f"Reading response at: {get_sim_time('ns')} ns")
    
    # Read response
    resp = await uart_sink.read(count=1)
    dut._log.info(f"Response received at: {get_sim_time('ns')} ns")
    dut._log.info(f"Response value: 0x{resp[0]:02X}")
    
    # Check response
    if resp[0] == 0x55:
        dut._log.info("✓ SUCCESS: Handshake ACK received")
    elif resp[0] == 0xFF:
        dut._log.warning("✗ NACK received - bootloader rejected command")
    else:
        assert False, f"Unexpected response: 0x{resp[0]:02X}"