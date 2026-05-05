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
    "function proposalSnapshot(uint256 proposalId) view returns (uint256)",
    "function proposalDeadline(uint256 proposalId) view returns (uint256)",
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
        document.getElementById('refreshBtn').onclick = loadProposals;
    } else {
        alert("Please install MetaMask!");
    }
}

async function connectWallet() {
    // Prompt MetaMask to connect (will show popup if not already connected)
    try {
        if (!window.ethereum) throw new Error('MetaMask not installed');

        // Ask MetaMask to connect accounts (this triggers the browser extension popup)
        await window.ethereum.request({ method: 'eth_requestAccounts' });

        // Use Ethers provider from the injected provider
        provider = new ethers.providers.Web3Provider(window.ethereum);
        signer = provider.getSigner();
        const address = await signer.getAddress();
        document.getElementById('accountArea').innerText = "Connected: " + address;

        // Instantiate contracts with signer so transactions are signed by MetaMask
        tokenContract = new ethers.Contract(GOVERNANCE_TOKEN_ADDRESS, TOKEN_ABI, signer);
        governorContract = new ethers.Contract(GOVERNOR_ADDRESS, GOVERNOR_ABI, signer);

        updateInfo(address);
        loadProposals();
    } catch (err) {
        console.error('Wallet connect failed', err);
        alert('Failed to connect wallet: ' + (err.message || err));
    }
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
    loadProposals();
}

function proposalStateLabel(stateId) {
    const labels = ["Pending", "Active", "Canceled", "Defeated", "Succeeded", "Queued", "Expired", "Executed"];
    return labels[Number(stateId)] || `Unknown (${stateId})`;
}

async function loadProposals() {
    if (!governorContract) {
        document.getElementById('proposalList').innerHTML = 'Connect wallet first.';
        return;
    }

    const filter = governorContract.filters.ProposalCreated();
    const logs = await governorContract.queryFilter(filter, 0, 'latest');
    const container = document.getElementById('proposalList');

    if (logs.length === 0) {
        container.innerHTML = '<p>No proposals found yet.</p>';
        return;
    }

    const latestBlock = await provider.getBlock('latest');
    const items = await Promise.all(logs.slice().reverse().map(async (log) => {
        const proposalId = log.args.proposalId.toString();
        const description = log.args.description;
        const stateId = await governorContract.state(proposalId);
        const [againstVotes, forVotes, abstainVotes] = await governorContract.proposalVotes(proposalId);
        const snapshot = await governorContract.proposalSnapshot(proposalId);
        const deadline = await governorContract.proposalDeadline(proposalId);
        const isFinished = latestBlock.number > Number(deadline);
        const results = isFinished || Number(stateId) >= 4
            ? `<p>Votes: For ${ethers.utils.formatEther(forVotes)} | Against ${ethers.utils.formatEther(againstVotes)} | Abstain ${ethers.utils.formatEther(abstainVotes)}</p>`
            : `<p>Voting is in progress.</p>`;

        return `
            <div class="proposal">
                <p><strong>${description}</strong></p>
                <p>ID: ${proposalId}</p>
                <p class="status">Status: ${proposalStateLabel(stateId)}</p>
                <p>Snapshot: ${snapshot.toString()} | Deadline: ${deadline.toString()}</p>
                ${results}
            </div>
        `;
    }));

    container.innerHTML = items.join('');
}

init();
