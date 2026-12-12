(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 9)
         (= (citythreat city2) 1)
         (= (citythreat city3) 4)
         (= (citythreat city4) 8)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 12)
         (route city0 city1)
         (= (timeTerre city1 city0) 12)
         (route city1 city0)
         (= (timeTerre city5 city1) 12)
         (route city5 city1)
         (= (timeTerre city1 city5) 12)
         (route city1 city5)
         (= (timeTerre city1 city2) 40)
         (route city1 city2)
         (= (timeTerre city1 city3) 22)
         (route city1 city3)
         (= (timeTerre city1 city4) 1)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 34)
         (route city0 city2)
         (= (timeTerre city2 city0) 34)
         (route city2 city0)
         (= (timeTerre city5 city2) 34)
         (route city5 city2)
         (= (timeTerre city2 city5) 34)
         (route city2 city5)
         (= (timeTerre city2 city1) 40)
         (route city2 city1)
         (= (timeTerre city2 city3) 18)
         (route city2 city3)
         (= (timeTerre city2 city4) 39)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 18)
         (route city0 city3)
         (= (timeTerre city3 city0) 18)
         (route city3 city0)
         (= (timeTerre city5 city3) 18)
         (route city5 city3)
         (= (timeTerre city3 city5) 18)
         (route city3 city5)
         (= (timeTerre city3 city1) 22)
         (route city3 city1)
         (= (timeTerre city3 city2) 18)
         (route city3 city2)
         (= (timeTerre city3 city4) 21)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 12)
         (route city0 city4)
         (= (timeTerre city4 city0) 12)
         (route city4 city0)
         (= (timeTerre city5 city4) 12)
         (route city5 city4)
         (= (timeTerre city4 city5) 12)
         (route city4 city5)
         (= (timeTerre city4 city1) 1)
         (route city4 city1)
         (= (timeTerre city4 city2) 39)
         (route city4 city2)
         (= (timeTerre city4 city3) 21)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at plane1 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 12 34 18 12 
; Costs : 
; 9 1 4 8 
; Central flights : 
; 0 40 22 1 
; 40 0 18 39 
; 22 18 0 21 
; 1 39 21 0 