// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract SharedGroupWallet {
    address public owner;
    string public fundName;
    uint public goalAmount;
    uint public deadline;
    uint public totalRaised;

    // Mapiranje adrese korisnika i ukupnog iznosa koji je uplatio
    mapping(address => uint) public contributions;

    // Struktura za čuvanje informacija o jednoj uplati
    struct Contribution {
        address contributor;
        uint amount;
        uint timestamp;
    }

    // Niz koji čuva istoriju svih uplata
    Contribution[] public contributionHistory;

    // Konstruktor koji se izvršava pri deploy-u i postavlja osnovne podatke fonda
    constructor(
        string memory _fundName,
        uint _goalAmount,
        uint _durationInMinutes
    ) {
        owner = msg.sender;
        fundName = _fundName;
        goalAmount = _goalAmount;
        deadline = block.timestamp + (_durationInMinutes * 1 minutes);
    }

    // Funkcija za uplatu ETH sredstava u fond
    function contribute() public payable {

        require(
            block.timestamp < deadline,
            "Fundraising period has ended"
        );

        require(
            msg.value > 0,
            "Contribution must be greater than 0"
        );

        contributions[msg.sender] += msg.value;
        totalRaised += msg.value;

        contributionHistory.push(
            Contribution(
                msg.sender,
                msg.value,
                block.timestamp
            )
        );
    }

    // Funkcija koja vraca trenutno stanje ETH sredstava na ugovoru
    function getContractBalance() public view returns(uint) {
        return address(this).balance;
    }

    // Funkcija koja vraca koliko jos ETH nedostaje do cilja
    function getRemainingAmount() public view returns(uint) {

        if(totalRaised >= goalAmount) {
            return 0;
        }

        return goalAmount - totalRaised;
    }

    // Funkcija proverava da li je cilj prikupljanja dostignut
    function isGoalReached() public view returns(bool) {
        return totalRaised >= goalAmount;
    }

    // Funkcija omogucava vlasniku da povuce sredstva ako je cilj dostignut
    function withdrawFunds() public {

        require(
            msg.sender == owner,
            "Only owner can withdraw funds"
        );

        require(
            totalRaised >= goalAmount,
            "Goal has not been reached"
        );

        (bool success, ) = payable(owner).call{value: address(this).balance}("");
        require(success, "Transfer failed");
    }

    // Funkcija omogucava korisnicima refundaciju ako cilj nije dostignut nakon isteka roka
    function requestRefund() public {

        require(
            block.timestamp >= deadline,
            "Fundraising period is still active"
        );

        require(
            totalRaised < goalAmount,
            "Goal was reached, refund not allowed"
        );

        uint contributedAmount = contributions[msg.sender];

        require(
            contributedAmount > 0,
            "No contributions found"
        );

        contributions[msg.sender] = 0;

        (bool success, ) = payable(msg.sender).call{value: contributedAmount}("");
        require(success, "Refund failed");
    }
}