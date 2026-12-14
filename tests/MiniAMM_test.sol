// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "../contracts/MiniAMM.sol";
import "../contracts/TestToken.sol";

contract MiniAMMTest {

    TestToken tokenA;
    TestToken tokenB;
    MiniAMM amm;

    function beforeEach() public {
        tokenA = new TestToken("Token A", "TKA");
        tokenB = new TestToken("Token B", "TKB");

        amm = new MiniAMM(tokenA, tokenB);

        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);
    }

    function createPool() internal {
        amm.addLiquidity(10000 ether, 10000 ether, 0);
    }

    // 1. Quote calculation
    function testQuote() public {
        uint256 result = amm.quote(100, 1000, 2000);

        Assert.equal(result, uint256(200), "Wrong quote");
    }

    // 2. Amount out calculation
    function testGetAmountOut() public {
        uint256 result = amm.getAmountOut(100, 1000, 1000);

        Assert.equal(result, uint256(90), "Wrong output");
    }

    // 3. Initial liquidity
    function testInitialLiquidity() public {
        createPool();

        Assert.equal(amm.reserveA(), 10000 ether, "Wrong reserve A");
        Assert.equal(amm.reserveB(), 10000 ether, "Wrong reserve B");
        Assert.equal(amm.totalSupply(), 10000 ether, "Wrong supply");
    }

    // 4. Minimum liquidity
    function testMinimumLiquidity() public {
        createPool();

        Assert.equal(
            amm.balanceOf(address(0xdEaD)),
            uint256(1000),
            "Minimum liquidity not locked"
        );
    }

    // 5. Additional liquidity
    function testAdditionalLiquidity() public {
        createPool();

        amm.addLiquidity(1000 ether, 1000 ether, 0);

        Assert.equal(amm.reserveA(), 11000 ether, "Wrong reserve A");
        Assert.equal(amm.reserveB(), 11000 ether, "Wrong reserve B");
        Assert.equal(amm.totalSupply(), 11000 ether, "Wrong supply");
    }

    // 6. Optimal liquidity amounts
    function testOptimalAmounts() public {
        createPool();

        (uint256 usedA, uint256 usedB, ) =
            amm.addLiquidity(1000 ether, 2000 ether, 0);

        Assert.equal(usedA, 1000 ether, "Wrong used A");
        Assert.equal(usedB, 1000 ether, "Wrong used B");
    }

    // 7. Remove liquidity
    function testRemoveLiquidity() public {
        createPool();

        amm.removeLiquidity(1000 ether, 0, 0);

        Assert.equal(amm.reserveA(), 9000 ether, "Wrong reserve A");
        Assert.equal(amm.reserveB(), 9000 ether, "Wrong reserve B");
        Assert.equal(amm.totalSupply(), 9000 ether, "Wrong supply");
    }

    // 8. Swap A to B
    function testSwapAtoB() public {
        createPool();

        uint256 expected = amm.getAmountOut(
            1000 ether,
            amm.reserveA(),
            amm.reserveB()
        );

        uint256 balanceBefore = tokenB.balanceOf(address(this));

        amm.swap(tokenA, 1000 ether, expected, address(this));

        Assert.equal(
            tokenB.balanceOf(address(this)) - balanceBefore,
            expected,
            "Wrong swap output"
        );

        Assert.equal(amm.reserveA(), 11000 ether, "Wrong reserve A");
    }

    // 9. Swap B to A
    function testSwapBtoA() public {
        createPool();

        uint256 expected = amm.getAmountOut(
            1000 ether,
            amm.reserveB(),
            amm.reserveA()
        );

        uint256 balanceBefore = tokenA.balanceOf(address(this));

        amm.swap(tokenB, 1000 ether, expected, address(this));

        Assert.equal(
            tokenA.balanceOf(address(this)) - balanceBefore,
            expected,
            "Wrong swap output"
        );

        Assert.equal(amm.reserveB(), 11000 ether, "Wrong reserve B");
    }

    // 10. Zero input
    function testZeroInput() public {
        createPool();

        try amm.swap(tokenA, 0, 0, address(this)) {
            Assert.ok(false, "Zero input accepted");
        } catch {
            Assert.ok(true, "Zero input rejected");
        }
    }

    // 11. Invalid token
    function testInvalidToken() public {
        createPool();

        TestToken invalidToken = new TestToken("Invalid", "INV");

        try amm.swap(invalidToken, 100 ether, 0, address(this)) {
            Assert.ok(false, "Invalid token accepted");
        } catch {
            Assert.ok(true, "Invalid token rejected");
        }
    }

    // 12. Slippage protection
    function testSlippage() public {
        createPool();

        try amm.swap(tokenA, 100 ether, 100000 ether, address(this)) {
            Assert.ok(false, "Slippage protection failed");
        } catch {
            Assert.ok(true, "Slippage protection works");
        }

        Assert.equal(amm.reserveA(), 10000 ether, "Reserve A changed");
        Assert.equal(amm.reserveB(), 10000 ether, "Reserve B changed");
    }

    // 13. Insufficient LP balance
    function testInsufficientLP() public {
        createPool();

        try amm.removeLiquidity(20000 ether, 0, 0) {
            Assert.ok(false, "Invalid withdrawal accepted");
        } catch {
            Assert.ok(true, "Invalid withdrawal rejected");
        }
    }

    // 14. Zero recipient
    function testZeroRecipient() public {
        createPool();

        try amm.swap(tokenA, 100 ether, 0, address(0)) {
            Assert.ok(false, "Zero recipient accepted");
        } catch {
            Assert.ok(true, "Zero recipient rejected");
        }
    }

    // 15. Get amount in
    function testGetAmountIn() public {
        uint256 result = amm.getAmountIn(90, 1000, 1000);

        Assert.equal(result, uint256(100), "Wrong amount in");
    }

    // 16. Skim
    function testSkim() public {
        createPool();

        uint256 balanceBefore = tokenA.balanceOf(address(this));

        tokenA.transfer(address(amm), 500 ether);
        amm.skim(address(this));

        Assert.equal(
            tokenA.balanceOf(address(this)),
            balanceBefore,
            "Skim failed"
        );

        Assert.equal(amm.reserveA(), 10000 ether, "Reserve changed");

        Assert.equal(
            tokenA.balanceOf(address(amm)),
            amm.reserveA(),
            "Balance mismatch"
        );
    }

    // 17. Sync
    function testSync() public {
        createPool();

        tokenA.transfer(address(amm), 500 ether);
        amm.sync();

        Assert.equal(amm.reserveA(), 10500 ether, "Sync failed");
        Assert.equal(amm.reserveB(), 10000 ether, "Reserve B changed");
        Assert.equal(amm.totalSupply(), 10000 ether, "Supply changed");
    }

    // 18. Constant product check
    function testConstantProduct() public {
        createPool();

        uint256 kBefore = amm.reserveA() * amm.reserveB();

        amm.swap(tokenA, 1000 ether, 0, address(this));

        uint256 kAfter = amm.reserveA() * amm.reserveB();

        Assert.ok(kAfter >= kBefore, "Constant product decreased");
    }

    // 19. Reserve balance consistency
    function testReserveConsistency() public {
        createPool();

        amm.swap(tokenA, 1000 ether, 0, address(this));
        amm.swap(tokenB, 500 ether, 0, address(this));
        amm.removeLiquidity(100 ether, 0, 0);

        Assert.equal(
            amm.reserveA(),
            tokenA.balanceOf(address(amm)),
            "Reserve A mismatch"
        );

        Assert.equal(
            amm.reserveB(),
            tokenB.balanceOf(address(amm)),
            "Reserve B mismatch"
        );
    }
}