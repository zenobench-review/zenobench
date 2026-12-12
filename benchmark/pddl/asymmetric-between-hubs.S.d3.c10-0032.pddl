(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 7)
         (= (citythreat city2) 0)
         (= (citythreat city3) 3)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 1280)
         (route city0 city1)
         (= (timeTerre city1 city0) 1280)
         (route city1 city0)
         (= (timeTerre city4 city1) 1729)
         (route city4 city1)
         (= (timeTerre city1 city4) 1729)
         (route city1 city4)
         (= (timeTerre city1 city2) 866)
         (route city1 city2)
         (= (timeTerre city1 city3) 315)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 1690)
         (route city0 city2)
         (= (timeTerre city2 city0) 1690)
         (route city2 city0)
         (= (timeTerre city4 city2) 1628)
         (route city4 city2)
         (= (timeTerre city2 city4) 1628)
         (route city2 city4)
         (= (timeTerre city2 city1) 866)
         (route city2 city1)
         (= (timeTerre city2 city3) 912)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 1591)
         (route city0 city3)
         (= (timeTerre city3 city0) 1591)
         (route city3 city0)
         (= (timeTerre city4 city3) 1436)
         (route city4 city3)
         (= (timeTerre city3 city4) 1436)
         (route city3 city4)
         (= (timeTerre city3 city1) 315)
         (route city3 city1)
         (= (timeTerre city3 city2) 912)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at person3 city4)
         (at person4 city4)
         (at person5 city4)
         (at plane1 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 1280 1690 1591 
; Durations (C_G side) : 
; 1729 1628 1436 
; Costs : 
; 7 0 3 
; Central flights : 
; 0 866 315 
; 866 0 912 
; 315 912 0 