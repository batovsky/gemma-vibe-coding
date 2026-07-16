
        // Initialize score variable
        let score = 0;

        // Get DOM elements
        const scoreDisplay = document.getElementById('score');
        const clickerButton = document.getElementById('clicker-button');
        const resetButton = document.getElementById('reset-button');

        // Function to update the score display
        function updateScoreDisplay() {
            scoreDisplay.textContent = `Score: ${score}`;
        }

        // Event listener for the click button
        clickerButton.addEventListener('click', function() {
            score++;
            updateScoreDisplay();
        });

        // Event listener for the reset button
        resetButton.addEventListener('click', function() {
            score = 0;
            updateScoreDisplay();
        });

        // Initial call to set the display correctly when the page loads
        updateScoreDisplay();
    