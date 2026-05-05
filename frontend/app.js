const GOVERNANCE_TOKEN_ADDRESS = "0x..."; // To be filled after deployment
const GOVERNOR_ADDRESS = "0x..."; // To be filled after deployment

const TOKEN_ABI = [
    "function balanceOf(address owner) view returns (uint256)",
    "function getVotes(address account) view returns (uint256)",
    "function delegates(address account) view returns (address)",
    "function delegate(address delegatee)"
];

const GOVERNOR_ABI = [
    "function state(uint256 proposalId) view returns (uint8)",
    "function castVote(uint256 proposalId, uint8 support) returns (uint256)",
    "function proposalVotes(uint256 proposalId) view returns (uint256 againstVotes, uint256 forVotes, uint256 abstainVotes)",
    "event ProposalCreated(uint256 proposalId, address proposer, address[] targets, uint256[] values, string[] signatures, bytes[] calldatas, uint256 voteStart, uint256 voteEnd, string description)"
];

let provider, signer, tokenContract, governorContract;

async function init() {
    if (window.ethereum) {
        provider = new ethers.providers.Web3Provider(window.ethereum);
        
        document.getElementById('connectBtn').onclick = connectWallet;
        document.getElementById('delegateBtn').onclick = delegateVotes;
        document.getElementById('voteBtn').onclick = castVote;
    } else {
        alert("Please install MetaMask!");
    }
}

async function connectWallet() {
    await provider.send("eth_requestAccounts", []);
    signer = provider.getSigner();
    const address = await signer.getAddress();
    document.getElementById('accountArea').innerText = "Connected: " + address;
    
    tokenContract = new ethers.Contract(GOVERNANCE_TOKEN_ADDRESS, TOKEN_ABI, signer);
    governorContract = new ethers.Contract(GOVERNOR_ADDRESS, GOVERNOR_ABI, signer);
    
    updateInfo(address);
    loadProposals();
}

async function updateInfo(address) {
    const balance = await tokenContract.balanceOf(address);
    const votes = await tokenContract.getVotes(address);
    const delegate = await tokenContract.delegates(address);
    
    document.getElementById('balance').innerText = ethers.utils.formatEther(balance);
    document.getElementById('votingPower').innerText = ethers.utils.formatEther(votes);
    document.getElementById('delegateAddr').innerText = delegate;
}

async function delegateVotes() {
    const to = document.getElementById('delegateTo').value;
    const tx = await tokenContract.delegate(to);
    await tx.wait();
    alert("Delegated successfully!");
    const address = await signer.getAddress();
    updateInfo(address);
}

async function castVote() {
    const id = document.getElementById('proposalId').value;
    const support = document.getElementById('voteSupport').value;
    const tx = await governorContract.castVote(id, support);
    await tx.wait();
    alert("Vote cast successfully!");
}

async function loadProposals() {
    // In a real app, we'd fetch from events or a subgraph
    // For this minimal demo, we'll just show a placeholder
    document.getElementById('proposalList').innerHTML = `
        <div class="proposal">
            <p><strong>Example Proposal</strong></p>
            <p>ID: 123456789...</p>
            <p class="status">Status: Active</p>
        </div>
    `;
}

init();
